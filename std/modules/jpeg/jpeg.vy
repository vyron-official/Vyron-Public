# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package jpeg

# jpeg - a complete pure-Vyron JPEG decoder plus header inspection.
#
#   import jpeg
#   var img = jpeg.decode("photo.jpg")            # png.Image, RGBA 8-bit
#   img.save("photo.png")
#   var up = jpeg.decode("phone.jpg", true)       # true = apply EXIF orientation
#   jpeg.to_png("photo.jpg", "photo.png")
#   let i = jpeg.info("photo.jpg")                # header only, no pixel work
#   println(i["width"], i["height"], i["progressive"], i["orientation"])
#
# Supported: baseline, extended-sequential and PROGRESSIVE Huffman JPEG, 8-bit,
# 1 (gray), 3 (YCbCr / RGB) and 4 (CMYK / YCCK, Adobe) components, any sampling
# factors, restart intervals, multiple scans, 8- and 16-bit quantisation tables.
# Chroma is upsampled with libjpeg-style triangle filtering for the common 2x
# cases, so output is within +-1 of libjpeg for typical files.
# Not supported (clear error): arithmetic coding, 12-bit, lossless, JPEG 2000.
#
# decode/decode_bytes return a png.Image; hold it with `var` if you mutate it.

import ffi
import png

sig u16(d: Int[], i: Int) -> Int { return d[i] * 256 + d[i + 1] }

sig fail(message: String) { ffi.fail("jpeg: " + message) }

# ---------------------------------------------------------------- inspection
sig exif_orientation(d: Int[], start: Int, length: Int) -> Int {
  # d[start..] = "Exif\0\0" + TIFF header
  let t = start + 6
  if t + 8 > start + length { return 0 }
  var little = true
  if d[t] == 77 { little = false }
  var o = 0
  if little { o = d[t + 4] + d[t + 5] * 256 + d[t + 6] * 65536 } else { o = d[t + 6] * 256 + d[t + 7] }
  let ifd = t + o
  if ifd + 2 > start + length { return 0 }
  var count = 0
  if little { count = d[ifd] + d[ifd + 1] * 256 } else { count = d[ifd] * 256 + d[ifd + 1] }
  var k = 0
  while k < count {
    let e = ifd + 2 + k * 12
    if e + 12 > start + length { return 0 }
    var tag = 0
    var value = 0
    if little {
      tag = d[e] + d[e + 1] * 256
      value = d[e + 8] + d[e + 9] * 256
    } else {
      tag = d[e] * 256 + d[e + 1]
      value = d[e + 8] * 256 + d[e + 9]
    }
    if tag == 274 { return value }
    k = k + 1
  }
  return 0
}

public sig is_jpeg_bytes(data: Int[]) -> Bool {
  return len(data) > 3 && data[0] == 255 && data[1] == 216 && data[2] == 255
}

public sig is_jpeg(path: String) -> Bool {
  return is_jpeg_bytes(ffi.read_file_bytes(path))
}

# Parse JPEG headers. Returns a Dict; throws RuntimeException if not a JPEG.
public sig info_bytes(data: Int[]) {
  if !is_jpeg_bytes(data) { fail("not a JPEG file") }
  var result = {"width": 0, "height": 0, "components": 0, "precision": 8, "progressive": false, "orientation": 0, "jfif": false, "density_x": 0, "density_y": 0, "bytes": len(data), "adobe_transform": -1, "restart_interval": 0, "arithmetic": false}
  var i = 2
  let n = len(data)
  while i + 4 <= n {
    if data[i] != 255 {
      i = i + 1
      continue
    }
    let marker = data[i + 1]
    if marker == 255 {
      i = i + 1
      continue
    }
    if marker == 216 || marker == 1 || (marker >= 208 && marker <= 215) {
      i = i + 2
      continue
    }
    if marker == 217 || marker == 218 { break }
    let size = u16(data, i + 2)
    let body = i + 4
    if marker == 224 && size >= 16 && data[body] == 74 && data[body + 1] == 70 {
      result["jfif"] = true
      if data[body + 7] != 0 {
        result["density_x"] = u16(data, body + 8)
        result["density_y"] = u16(data, body + 10)
      }
    }
    if marker == 225 && size >= 14 && data[body] == 69 && data[body + 1] == 120 {
      result["orientation"] = exif_orientation(data, body, size - 2)
    }
    if marker == 238 && size >= 14 && data[body] == 65 && data[body + 1] == 100 {
      result["adobe_transform"] = data[body + 11]
    }
    if marker == 221 { result["restart_interval"] = u16(data, body) }
    let is_sof = marker >= 192 && marker <= 207 && marker != 196 && marker != 200 && marker != 204
    if is_sof {
      result["precision"] = data[body]
      result["height"] = u16(data, body + 1)
      result["width"] = u16(data, body + 3)
      result["components"] = data[body + 5]
      result["progressive"] = (marker == 194 || marker == 198 || marker == 202 || marker == 206)
      result["arithmetic"] = marker >= 201
    }
    i = i + 2 + size
  }
  if result["width"] == 0 { fail("no frame header found (truncated file?)") }
  return result
}

public sig info(path: String) {
  return info_bytes(ffi.read_file_bytes(path))
}

# True when the image must be rotated/flipped for display (EXIF orientation > 1).
public sig needs_rotation(path: String) -> Bool {
  let o = info(path)["orientation"]
  return o > 1
}

# ------------------------------------------------------------------- decoder
class JpegComponent {
  public var id: Int = 0
  public var h: Int = 1
  public var v: Int = 1
  public var tq: Int = 0
  public var bw: Int = 0        # allocated blocks per row (MCU padded)
  public var bh: Int = 0
  public var cw: Int = 0        # real sample width / height of this component
  public var ch: Int = 0
  public var pred: Int = 0
  public var coef: Int[] = []   # bw*bh blocks of 64 coefficients, natural order
  public var plane: Int[] = []  # decoded samples, (bw*8) x (bh*8)
}

class JpegDecoder {
  public var d: Int[] = []
  public var pos: Int = 0
  public var zz: Int[] = []
  public var qt: Int[][] = []
  public var hmax_code: Int[][] = []
  public var hmin_code: Int[][] = []
  public var hptr: Int[][] = []
  public var hvals: Int[][] = []
  public var comps: JpegComponent[] = []
  public var width: Int = 0
  public var height: Int = 0
  public var hmax: Int = 1
  public var vmax: Int = 1
  public var mcux: Int = 0
  public var mcuy: Int = 0
  public var progressive: Bool = false
  public var restart: Int = 0
  public var adobe: Int = -1
  public var have_frame: Bool = false
  public var orientation: Int = 0
  # entropy-coded segment state
  public var eb: Int[] = []
  public var elen: Int = 0
  public var ep: Int = 0
  public var bitbuf: Int = 0
  public var bitcnt: Int = 0
  public var eobrun: Int = 0
  public var rst_at: Int[] = []

  init(data: Int[]) {
    this.d = data
    this.zz = [0, 1, 8, 16, 9, 2, 3, 10, 17, 24, 32, 25, 18, 11, 4, 5, 12, 19, 26, 33, 40, 48, 41, 34, 27, 20, 13, 6, 7, 14, 21, 28, 35, 42, 49, 56, 57, 50, 43, 36, 29, 22, 15, 23, 30, 37, 44, 51, 58, 59, 52, 45, 38, 31, 39, 46, 53, 60, 61, 54, 47, 55, 62, 63]
    var i = 0
    while i < 4 {
      var q: Int[] = []
      var k = 0
      while k < 64 {
        q.add(1)
        k = k + 1
      }
      this.qt.add(q)
      i = i + 1
    }
    i = 0
    while i < 8 {
      this.hmax_code.add([])
      this.hmin_code.add([])
      this.hptr.add([])
      this.hvals.add([])
      i = i + 1
    }
  }

  # ---- bit reader over the de-stuffed entropy segment
  public sig bits(n: Int) -> Int {
    if n == 0 { return 0 }
    while this.bitcnt < n {
      var b = 0
      if this.ep < this.elen { b = this.eb[this.ep] }
      this.ep = this.ep + 1
      this.bitbuf = ((this.bitbuf << 8) | b) & 4294967295
      this.bitcnt = this.bitcnt + 8
    }
    this.bitcnt = this.bitcnt - n
    return (this.bitbuf >> this.bitcnt) & ((1 << n) - 1)
  }

  public sig bit() -> Int { return this.bits(1) }

  public sig extend(v: Int, t: Int) -> Int {
    if t == 0 { return 0 }
    if v < (1 << (t - 1)) { return v - (1 << t) + 1 }
    return v
  }

  public sig huff(slot: Int) -> Int {
    let maxc = this.hmax_code[slot]
    let minc = this.hmin_code[slot]
    let ptr = this.hptr[slot]
    var code = 0
    var l = 1
    while l <= 16 {
      code = (code << 1) | this.bits(1)
      if maxc[l] >= 0 && code <= maxc[l] {
        return this.hvals[slot][ptr[l] + code - minc[l]]
      }
      l = l + 1
    }
    fail("corrupt Huffman code")
    return 0
  }

  public sig define_huffman(slot: Int, counts: Int[], vals: Int[]) {
    var maxc: Int[] = [-1]
    var minc: Int[] = [0]
    var ptr: Int[] = [0]
    var code = 0
    var k = 0
    var l = 1
    while l <= 16 {
      ptr.add(k)
      minc.add(code)
      let c = counts[l - 1]
      code = code + c
      k = k + c
      if c > 0 { maxc.add(code - 1) } else { maxc.add(-1) }
      code = code << 1
      l = l + 1
    }
    this.hmax_code[slot] = maxc
    this.hmin_code[slot] = minc
    this.hptr[slot] = ptr
    this.hvals[slot] = vals
  }

  # ---- marker segments
  public sig read_dqt(start: Int, end: Int) {
    var p = start
    while p < end {
      let pq = this.d[p] >> 4
      let tq = this.d[p] & 15
      p = p + 1
      if tq > 3 { fail("bad quantisation table id") }
      var k = 0
      while k < 64 {
        var v = 0
        if pq == 0 {
          v = this.d[p]
          p = p + 1
        } else {
          v = u16(this.d, p)
          p = p + 2
        }
        this.qt[tq][this.zz[k]] = v
        k = k + 1
      }
    }
  }

  public sig read_dht(start: Int, end: Int) {
    var p = start
    while p < end {
      let tc = this.d[p] >> 4
      let th = this.d[p] & 15
      p = p + 1
      if th > 3 || tc > 1 { fail("bad Huffman table id") }
      var counts: Int[] = []
      var total = 0
      var k = 0
      while k < 16 {
        counts.add(this.d[p + k])
        total = total + this.d[p + k]
        k = k + 1
      }
      p = p + 16
      var vals: Int[] = []
      k = 0
      while k < total {
        vals.add(this.d[p + k])
        k = k + 1
      }
      p = p + total
      this.define_huffman(tc * 4 + th, counts, vals)
    }
  }

  public sig read_sof(marker: Int, p: Int) {
    if marker == 192 || marker == 193 || marker == 194 {
      this.progressive = marker == 194
    } else if marker >= 201 && marker <= 207 && marker != 204 {
      fail("arithmetic-coded JPEG is not supported")
    } else if marker == 195 || marker == 197 || marker == 198 || marker == 199 {
      fail("lossless / hierarchical JPEG is not supported")
    } else {
      fail("unsupported JPEG process (SOF" + str(marker - 192) + ")")
    }
    if this.have_frame { fail("multiple frame headers") }
    if this.d[p] != 8 { fail("only 8-bit precision is supported (got " + str(this.d[p]) + ")") }
    this.height = u16(this.d, p + 1)
    this.width = u16(this.d, p + 3)
    let n = this.d[p + 5]
    if this.width == 0 || this.height == 0 { fail("zero image size (DNL not supported)") }
    if n != 1 && n != 3 && n != 4 { fail("unsupported component count " + str(n)) }
    var i = 0
    while i < n {
      var c = new JpegComponent()
      c.id = this.d[p + 6 + i * 3]
      c.h = this.d[p + 7 + i * 3] >> 4
      c.v = this.d[p + 7 + i * 3] & 15
      c.tq = this.d[p + 8 + i * 3] & 3
      if c.h < 1 || c.h > 4 || c.v < 1 || c.v > 4 { fail("bad sampling factors") }
      if c.h > this.hmax { this.hmax = c.h }
      if c.v > this.vmax { this.vmax = c.v }
      this.comps.add(c)
      i = i + 1
    }
    this.mcux = (this.width + 8 * this.hmax - 1) / (8 * this.hmax)
    this.mcuy = (this.height + 8 * this.vmax - 1) / (8 * this.vmax)
    for c in this.comps {
      c.bw = this.mcux * c.h
      c.bh = this.mcuy * c.v
      c.cw = (this.width * c.h + this.hmax - 1) / this.hmax
      c.ch = (this.height * c.v + this.vmax - 1) / this.vmax
      var coef: Int[] = []
      let total = c.bw * c.bh * 64
      var k = 0
      while k < total {
        coef.add(0)
        k = k + 1
      }
      c.coef = coef
    }
    this.have_frame = true
  }

  # ---- one scan
  # Copies the entropy-coded data after `p` into `eb`, removing byte stuffing
  # and recording restart-marker boundaries. Returns the position of the next marker.
  public sig load_entropy(p: Int) -> Int {
    var out: Int[] = []
    var rst: Int[] = []
    var i = p
    let n = len(this.d)
    while i < n {
      let b = this.d[i]
      if b != 255 {
        out.add(b)
        i = i + 1
        continue
      }
      if i + 1 >= n { break }
      let m = this.d[i + 1]
      if m == 0 {
        out.add(255)
        i = i + 2
      } else if m >= 208 && m <= 215 {
        rst.add(len(out))
        i = i + 2
      } else if m == 255 {
        i = i + 1
      } else {
        break
      }
    }
    this.eb = out
    this.elen = len(out)
    this.rst_at = rst
    return i
  }

  public sig reset_reader(at: Int) {
    this.ep = at
    this.bitbuf = 0
    this.bitcnt = 0
    this.eobrun = 0
    for c in this.comps { c.pred = 0 }
  }

  public sig decode_block(c: JpegComponent, base: Int, dcslot: Int, acslot: Int, ss: Int, se: Int, ah: Int, al: Int) {
    if !this.progressive {
      let t = this.huff(dcslot)
      var diff = 0
      if t > 0 { diff = this.extend(this.bits(t), t) }
      c.pred = c.pred + diff
      c.coef[base] = c.pred
      var k = 1
      while k < 64 {
        let rs = this.huff(acslot)
        let s = rs & 15
        let r = rs >> 4
        if s == 0 {
          if r == 15 {
            k = k + 16
            continue
          }
          break
        }
        k = k + r
        if k > 63 { break }
        c.coef[base + this.zz[k]] = this.extend(this.bits(s), s)
        k = k + 1
      }
      return
    }
    if ss == 0 {
      if ah == 0 {
        let t = this.huff(dcslot)
        var diff = 0
        if t > 0 { diff = this.extend(this.bits(t), t) }
        c.pred = c.pred + diff
        c.coef[base] = c.pred * (1 << al)
      } else {
        if this.bit() == 1 { c.coef[base] = c.coef[base] | (1 << al) }
      }
      return
    }
    if ah == 0 {
      # AC first pass
      if this.eobrun > 0 {
        this.eobrun = this.eobrun - 1
        return
      }
      var k = ss
      while k <= se {
        let rs = this.huff(acslot)
        let s = rs & 15
        let r = rs >> 4
        if s == 0 {
          if r < 15 {
            this.eobrun = (1 << r) - 1
            if r > 0 { this.eobrun = this.eobrun + this.bits(r) }
            break
          }
          k = k + 16
          continue
        }
        k = k + r
        if k > 63 { break }
        c.coef[base + this.zz[k]] = this.extend(this.bits(s), s) * (1 << al)
        k = k + 1
      }
      return
    }
    # AC refinement pass
    let p1 = 1 << al
    let m1 = 0 - p1
    var k = ss
    if this.eobrun == 0 {
      while k <= se {
        let rs = this.huff(acslot)
        var s = rs & 15
        var r = rs >> 4
        if s == 0 {
          if r < 15 {
            this.eobrun = 1 << r
            if r > 0 { this.eobrun = this.eobrun + this.bits(r) }
            break
          }
        } else {
          if this.bit() == 1 { s = p1 } else { s = m1 }
        }
        while k <= se {
          let idx = base + this.zz[k]
          let cur = c.coef[idx]
          if cur != 0 {
            if this.bit() == 1 {
              var mag = cur
              if mag < 0 { mag = 0 - mag }
              if (mag & p1) == 0 {
                if cur >= 0 { c.coef[idx] = cur + p1 } else { c.coef[idx] = cur + m1 }
              }
            }
          } else {
            r = r - 1
            if r < 0 { break }
          }
          k = k + 1
        }
        if s != 0 && k <= 63 { c.coef[base + this.zz[k]] = s }
        k = k + 1
      }
    }
    if this.eobrun > 0 {
      while k <= se {
        let idx = base + this.zz[k]
        let cur = c.coef[idx]
        if cur != 0 {
          if this.bit() == 1 {
            var mag = cur
            if mag < 0 { mag = 0 - mag }
            if (mag & p1) == 0 {
              if cur >= 0 { c.coef[idx] = cur + p1 } else { c.coef[idx] = cur + m1 }
            }
          }
        }
        k = k + 1
      }
      this.eobrun = this.eobrun - 1
    }
  }

  public sig read_scan(p: Int) -> Int {
    if !this.have_frame { fail("scan before frame header") }
    let ns = this.d[p]
    var sc: JpegComponent[] = []
    var dcs: Int[] = []
    var acs: Int[] = []
    var i = 0
    while i < ns {
      let cid = this.d[p + 1 + i * 2]
      let tabs = this.d[p + 2 + i * 2]
      var found = false
      for c in this.comps {
        if c.id == cid && !found {
          sc.add(c)
          found = true
        }
      }
      if !found { fail("scan references unknown component " + str(cid)) }
      dcs.add(tabs >> 4)
      acs.add(4 + (tabs & 15))
      i = i + 1
    }
    let ss = this.d[p + 1 + ns * 2]
    var se = this.d[p + 2 + ns * 2]
    let a = this.d[p + 3 + ns * 2]
    let ah = a >> 4
    let al = a & 15
    if !this.progressive {
      se = 63
    } else if se > 63 || ss > se || (ss == 0 && se != 0) || (ss > 0 && ns != 1) {
      fail("bad progressive scan parameters")
    }
    let next = this.load_entropy(p + 2 * ns + 4)
    this.reset_reader(0)
    var rst_index = 0
    var count = 0
    if ns == 1 {
      # non-interleaved: component's own block grid (not MCU padded)
      var c = sc[0]
      let bxn = (c.cw + 7) / 8
      let byn = (c.ch + 7) / 8
      var by = 0
      while by < byn {
        var bx = 0
        while bx < bxn {
          if this.restart > 0 && count > 0 && count % this.restart == 0 {
            rst_index = this.next_restart(rst_index)
          }
          this.decode_block(c, (by * c.bw + bx) * 64, dcs[0], acs[0], ss, se, ah, al)
          count = count + 1
          bx = bx + 1
        }
        by = by + 1
      }
    } else {
      var my = 0
      while my < this.mcuy {
        var mx = 0
        while mx < this.mcux {
          if this.restart > 0 && count > 0 && count % this.restart == 0 {
            rst_index = this.next_restart(rst_index)
          }
          var ci = 0
          while ci < ns {
            var c = sc[ci]
            var vy = 0
            while vy < c.v {
              var hx = 0
              while hx < c.h {
                let bx = mx * c.h + hx
                let by = my * c.v + vy
                this.decode_block(c, (by * c.bw + bx) * 64, dcs[ci], acs[ci], ss, se, ah, al)
                hx = hx + 1
              }
              vy = vy + 1
            }
            ci = ci + 1
          }
          count = count + 1
          mx = mx + 1
        }
        my = my + 1
      }
    }
    return next
  }

  public sig next_restart(index: Int) -> Int {
    if index < len(this.rst_at) {
      this.reset_reader(this.rst_at[index])
    } else {
      this.reset_reader(this.elen)
    }
    return index + 1
  }

  # ---- top-level parse
  public sig parse() {
    let n = len(this.d)
    if !is_jpeg_bytes(this.d) { fail("not a JPEG file") }
    var p = 2
    var seen_scan = false
    while p + 4 <= n {
      if this.d[p] != 255 {
        p = p + 1
        continue
      }
      let marker = this.d[p + 1]
      if marker == 255 {
        p = p + 1
        continue
      }
      if marker == 216 || marker == 1 || (marker >= 208 && marker <= 215) || marker == 0 {
        p = p + 2
        continue
      }
      if marker == 217 { break }
      let size = u16(this.d, p + 2)
      let body = p + 4
      let end = p + 2 + size
      if end > n { fail("truncated marker segment") }
      if marker == 219 {
        this.read_dqt(body, end)
      } else if marker == 196 {
        this.read_dht(body, end)
      } else if marker == 221 {
        this.restart = u16(this.d, body)
      } else if marker == 238 && size >= 14 && this.d[body] == 65 && this.d[body + 1] == 100 {
        this.adobe = this.d[body + 11]
      } else if marker == 225 && size >= 14 && this.d[body] == 69 && this.d[body + 1] == 120 {
        this.orientation = exif_orientation(this.d, body, size - 2)
      } else if marker >= 192 && marker <= 207 && marker != 196 && marker != 200 && marker != 204 {
        this.read_sof(marker, body)
      } else if marker == 218 {
        p = this.read_scan(body)
        seen_scan = true
        continue
      }
      p = end
    }
    if !this.have_frame { fail("no frame header found") }
    if !seen_scan { fail("no image data (no scan found)") }
  }

  # ---- inverse DCT of every block into component planes
  public sig reconstruct() {
    # T[x*8+u] = C(u)/2 * cos((2x+1) u pi / 16)
    var table: Float[] = []
    var x = 0
    while x < 8 {
      var u = 0
      while u < 8 {
        var cu = 1.0
        if u == 0 { cu = 0.7071067811865476 }
        table.add(cu * 0.5 * cos_f((2.0 * x + 1.0) * u * 3.141592653589793 / 16.0))
        u = u + 1
      }
      x = x + 1
    }
    for c in this.comps {
      let pw = c.bw * 8
      var plane: Int[] = []
      let total = pw * c.bh * 8
      var z = 0
      while z < total {
        plane.add(128)
        z = z + 1
      }
      let q = this.qt[c.tq]
      var by = 0
      while by < c.bh {
        var bx = 0
        while bx < c.bw {
          let base = (by * c.bw + bx) * 64
          var ac = false
          var k = 1
          while k < 64 {
            if c.coef[base + k] != 0 {
              ac = true
              break
            }
            k = k + 1
          }
          let ox = bx * 8
          let oy = by * 8
          if !ac {
            var dc = c.coef[base] * q[0]
            var val = 128 + ((dc + 4 + (dc >> 63)) >> 3)
            if val < 0 { val = 0 }
            if val > 255 { val = 255 }
            var yy = 0
            while yy < 8 {
              var xx = 0
              while xx < 8 {
                plane[(oy + yy) * pw + ox + xx] = val
                xx = xx + 1
              }
              yy = yy + 1
            }
          } else {
            var tmp: Float[] = []
            var f = 0
            while f < 64 {
              tmp.add(0.0)
              f = f + 1
            }
            # columns: for each column u, transform over v -> y
            var u = 0
            while u < 8 {
              var yy = 0
              while yy < 8 {
                var sum = 0.0
                var v = 0
                while v < 8 {
                  let cf = c.coef[base + v * 8 + u]
                  if cf != 0 { sum = sum + table[yy * 8 + v] * (cf * q[v * 8 + u]) }
                  v = v + 1
                }
                tmp[yy * 8 + u] = sum
                yy = yy + 1
              }
              u = u + 1
            }
            var yy = 0
            while yy < 8 {
              var xx = 0
              while xx < 8 {
                var sum = 0.0
                var u2 = 0
                while u2 < 8 {
                  sum = sum + table[xx * 8 + u2] * tmp[yy * 8 + u2]
                  u2 = u2 + 1
                }
                var val = 128 + round_f(sum)
                if val < 0 { val = 0 }
                if val > 255 { val = 255 }
                plane[(oy + yy) * pw + ox + xx] = val
                xx = xx + 1
              }
              yy = yy + 1
            }
          }
          bx = bx + 1
        }
        by = by + 1
      }
      c.plane = plane
    }
  }

  # ---- upsample one component to full image resolution (width x height)
  public sig full_plane(c: JpegComponent) -> Int[] {
    let pw = c.bw * 8
    let w = this.width
    let h = this.height
    var out: Int[] = []
    let rx = this.hmax / c.h
    let ry = this.vmax / c.v
    let exact = (this.hmax % c.h == 0) && (this.vmax % c.v == 0)
    var y = 0
    if rx == 1 && ry == 1 && exact {
      while y < h {
        var x = 0
        while x < w {
          out.add(c.plane[y * pw + x])
          x = x + 1
        }
        y = y + 1
      }
      return out
    }
    if exact && rx == 2 && ry == 1 {
      # h2v1 triangle: out[2i] = (3a + prev + 1) >> 2 ; out[2i+1] = (3a + next + 2) >> 2
      while y < h {
        var x = 0
        while x < w {
          let i = x >> 1
          let cur = c.plane[y * pw + i]
          var nb = 0
          if (x & 1) == 0 {
            if i > 0 { nb = c.plane[y * pw + i - 1] } else { nb = cur }
            out.add((3 * cur + nb + 1) >> 2)
          } else {
            if i + 1 < c.cw { nb = c.plane[y * pw + i + 1] } else { nb = cur }
            out.add((3 * cur + nb + 2) >> 2)
          }
          x = x + 1
        }
        y = y + 1
      }
      return out
    }
    if exact && rx == 2 && ry == 2 {
      # h2v2 triangle (libjpeg): vertical 3:1 then horizontal 3:1, /16 with +8 / +7
      while y < h {
        let j = y >> 1
        var j2 = j
        if (y & 1) == 0 {
          if j > 0 { j2 = j - 1 }
        } else {
          if j + 1 < c.ch { j2 = j + 1 }
        }
        var x = 0
        while x < w {
          let i = x >> 1
          let this_sum = 3 * c.plane[j * pw + i] + c.plane[j2 * pw + i]
          var i2 = i
          if (x & 1) == 0 {
            if i > 0 { i2 = i - 1 }
            let nb = 3 * c.plane[j * pw + i2] + c.plane[j2 * pw + i2]
            out.add((3 * this_sum + nb + 8) >> 4)
          } else {
            if i + 1 < c.cw { i2 = i + 1 }
            let nb = 3 * c.plane[j * pw + i2] + c.plane[j2 * pw + i2]
            out.add((3 * this_sum + nb + 7) >> 4)
          }
          x = x + 1
        }
        y = y + 1
      }
      return out
    }
    # general sampling ratios: replicate
    while y < h {
      let sy = y * c.v / this.vmax
      var x = 0
      while x < w {
        out.add(c.plane[sy * pw + x * c.h / this.hmax])
        x = x + 1
      }
      y = y + 1
    }
    return out
  }

  public sig to_image() -> png.Image {
    let w = this.width
    let h = this.height
    let n = len(this.comps)
    var planes: Int[][] = []
    for c in this.comps { planes.add(this.full_plane(c)) }
    var out: Int[] = []
    let total = w * h
    var crr: Int[] = []
    var cbb: Int[] = []
    var crg: Int[] = []
    var cbg: Int[] = []
    var t = 0
    while t < 256 {
      let k = t - 128
      crr.add((91881 * k + 32768) >> 16)
      cbb.add((116130 * k + 32768) >> 16)
      crg.add(-46802 * k)
      cbg.add(-22554 * k + 32768)
      t = t + 1
    }
    var i = 0
    if n == 1 {
      let g = planes[0]
      while i < total {
        let v = g[i]
        out.add(v)
        out.add(v)
        out.add(v)
        out.add(255)
        i = i + 1
      }
    } else if n == 3 {
      let p0 = planes[0]
      let p1 = planes[1]
      let p2 = planes[2]
      var rgb = false
      if this.adobe == 0 { rgb = true }
      if this.adobe < 0 && this.comps[0].id == 82 && this.comps[1].id == 71 && this.comps[2].id == 66 { rgb = true }
      while i < total {
        if rgb {
          out.add(p0[i])
          out.add(p1[i])
          out.add(p2[i])
        } else {
          let y = p0[i]
          let cb = p1[i]
          let cr = p2[i]
          var r = y + crr[cr]
          var g = y + ((cbg[cb] + crg[cr]) >> 16)
          var b = y + cbb[cb]
          if r < 0 { r = 0 }
          if r > 255 { r = 255 }
          if g < 0 { g = 0 }
          if g > 255 { g = 255 }
          if b < 0 { b = 0 }
          if b > 255 { b = 255 }
          out.add(r)
          out.add(g)
          out.add(b)
        }
        out.add(255)
        i = i + 1
      }
    } else {
      # 4 components: Adobe CMYK (stored inverted) or YCCK
      let p0 = planes[0]
      let p1 = planes[1]
      let p2 = planes[2]
      let p3 = planes[3]
      while i < total {
        var r = p0[i]
        var g = p1[i]
        var b = p2[i]
        if this.adobe == 2 {
          let y = p0[i]
          let cb = p1[i]
          let cr = p2[i]
          r = y + crr[cr]
          g = y + ((cbg[cb] + crg[cr]) >> 16)
          b = y + cbb[cb]
          if r < 0 { r = 0 }
          if r > 255 { r = 255 }
          if g < 0 { g = 0 }
          if g > 255 { g = 255 }
          if b < 0 { b = 0 }
          if b > 255 { b = 255 }
        }
        let k = p3[i]
        out.add((r * k + 127) / 255)
        out.add((g * k + 127) / 255)
        out.add((b * k + 127) / 255)
        out.add(255)
        i = i + 1
      }
    }
    return new png.Image(w, h, out)
  }
}

# Round half away from zero to Int.
sig round_f(x: Float) -> Int {
  if x >= 0.0 { return int(x + 0.5) }
  return 0 - int(0.5 - x)
}

# Taylor-series cosine (range reduced); enough precision for the IDCT table.
sig cos_f(x: Float) -> Float {
  let two_pi = 6.283185307179586
  var a = x
  while a > 3.141592653589793 { a = a - two_pi }
  while a < -3.141592653589793 { a = a + two_pi }
  var term = 1.0
  var sum = 1.0
  var n = 1
  while n < 14 {
    term = 0.0 - term * a * a / ((2.0 * n - 1.0) * (2.0 * n))
    sum = sum + term
    n = n + 1
  }
  return sum
}

# Apply an EXIF orientation (1..8) to an image; returns a new png.Image.
public sig orient(img: png.Image, orientation: Int) -> png.Image {
  if orientation < 2 || orientation > 8 { return img }
  let w = img.width
  let h = img.height
  var dw = w
  var dh = h
  if orientation >= 5 {
    dw = h
    dh = w
  }
  var out: Int[] = []
  var y = 0
  while y < dh {
    var x = 0
    while x < dw {
      var sx = x
      var sy = y
      if orientation == 2 { sx = w - 1 - x }
      if orientation == 3 {
        sx = w - 1 - x
        sy = h - 1 - y
      }
      if orientation == 4 { sy = h - 1 - y }
      if orientation == 5 {
        sx = y
        sy = x
      }
      if orientation == 6 {
        sx = y
        sy = h - 1 - x
      }
      if orientation == 7 {
        sx = w - 1 - y
        sy = h - 1 - x
      }
      if orientation == 8 {
        sx = w - 1 - y
        sy = x
      }
      let i = (sy * w + sx) * 4
      out.add(img.data[i])
      out.add(img.data[i + 1])
      out.add(img.data[i + 2])
      out.add(img.data[i + 3])
      x = x + 1
    }
    y = y + 1
  }
  return new png.Image(dw, dh, out)
}

# Decode JPEG bytes to an RGBA png.Image. With auto_orient the EXIF
# orientation is applied so the result is upright.
public sig decode_bytes(data: Int[], auto_orient: Bool = false) -> png.Image {
  var dec = new JpegDecoder(data)
  dec.parse()
  dec.reconstruct()
  var img = dec.to_image()
  if auto_orient { return orient(img, dec.orientation) }
  return img
}

public sig decode(path: String, auto_orient: Bool = false) -> png.Image {
  return decode_bytes(ffi.read_file_bytes(path), auto_orient)
}

# Convenience: JPEG file -> PNG file.
public sig to_png(source: String, target: String, auto_orient: Bool = false) -> Bool {
  var img = decode(source, auto_orient)
  return img.save(target)
}
