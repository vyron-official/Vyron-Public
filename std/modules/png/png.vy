# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package png

# png - read and write PNG images through libpng's simplified API.
#
#   import png
#   var img = png.read("photo.png")            # always decoded to 8-bit RGBA
#   println(img.width, img.height)
#   println(img.pixel(0, 0))                   # [r, g, b, a]
#   img.put(1, 1, [255, 0, 0, 255])
#   var small = img.resize(32, 32)             # nearest neighbour
#   small.grayscale().save("small_gray.png")
#   var blank = png.create(64, 64, [0, 0, 0, 255])
#   println(png.info("photo.png"))             # {width: .., height: ..}
#
# Pixels live in `img.data`, a flat Int[] (R,G,B,A per pixel, row-major).
# Use `var` (not `let`) for images you modify. Errors throw RuntimeException.

import ffi

class PngApi {
  public var lib: ffi.Library
  public var begin_read: ffi.Func
  public var finish_read: ffi.Func
  public var write_file: ffi.Func
  public var free_image: ffi.Func

  init() {
    this.lib = ffi.find(["libpng.so", "libpng16.so", "libpng16.so.16", "libpng.dylib"])
    this.begin_read = this.lib.bind("png_image_begin_read_from_file", "i32(ptr,cstr)")
    this.finish_read = this.lib.bind("png_image_finish_read", "i32(ptr,ptr,ptr,i32,ptr)")
    this.write_file = this.lib.bind("png_image_write_to_file", "i32(ptr,cstr,i32,ptr,i32,ptr)")
    this.free_image = this.lib.bind("png_image_free", "void(ptr)")
  }
}

# png_image (libpng 1.6, 64-bit): version u32@8, width@12, height@16, format@20,
# flags@24, colormap_entries@28, warning_or_error@32, message[64]@36; size 104.
sig image_error(image: ffi.Buffer, what: String) {
  ffi.fail("png: " + what + ": " + ffi.cstring(image.raw + 36))
}

public class Image {
  public var width: Int = 0
  public var height: Int = 0
  public var data: Int[] = []

  init(width: Int, height: Int, data: Int[]) {
    this.width = width
    this.height = height
    this.data = data
  }

  public sig pixel(x: Int, y: Int) {
    this.check(x, y)
    let i = (y * this.width + x) * 4
    return [this.data[i], this.data[i + 1], this.data[i + 2], this.data[i + 3]]
  }

  public sig put(x: Int, y: Int, rgba: Int[]) {
    this.check(x, y)
    let i = (y * this.width + x) * 4
    this.data[i] = rgba[0] & 255
    this.data[i + 1] = rgba[1] & 255
    this.data[i + 2] = rgba[2] & 255
    if len(rgba) > 3 { this.data[i + 3] = rgba[3] & 255 } else { this.data[i + 3] = 255 }
  }

  public sig check(x: Int, y: Int) {
    if x < 0 || y < 0 || x >= this.width || y >= this.height {
      ffi.fail("png: pixel (" + str(x) + ", " + str(y) + ") is outside " + str(this.width) + "x" + str(this.height))
    }
  }

  public sig fill(rgba: Int[]) {
    var y = 0
    while y < this.height {
      var x = 0
      while x < this.width {
        this.put(x, y, rgba)
        x = x + 1
      }
      y = y + 1
    }
  }

  public sig copy() -> Image {
    var d: Int[] = []
    for v in this.data { d.add(v) }
    return new Image(this.width, this.height, d)
  }

  public sig flip_horizontal() -> Image {
    var out = new Image(this.width, this.height, this.copy().data)
    var y = 0
    while y < this.height {
      var x = 0
      while x < this.width {
        out.put(this.width - 1 - x, y, this.pixel(x, y))
        x = x + 1
      }
      y = y + 1
    }
    return out
  }

  public sig flip_vertical() -> Image {
    var out = new Image(this.width, this.height, this.copy().data)
    var y = 0
    while y < this.height {
      var x = 0
      while x < this.width {
        out.put(x, this.height - 1 - y, this.pixel(x, y))
        x = x + 1
      }
      y = y + 1
    }
    return out
  }

  public sig grayscale() -> Image {
    var out = this.copy()
    var i = 0
    while i < len(out.data) {
      let g = (out.data[i] * 299 + out.data[i + 1] * 587 + out.data[i + 2] * 114) / 1000
      out.data[i] = g
      out.data[i + 1] = g
      out.data[i + 2] = g
      i = i + 4
    }
    return out
  }

  public sig crop(x0: Int, y0: Int, w: Int, h: Int) -> Image {
    var out = create(w, h, [0, 0, 0, 0])
    var y = 0
    while y < h {
      var x = 0
      while x < w {
        if x0 + x < this.width && y0 + y < this.height { out.put(x, y, this.pixel(x0 + x, y0 + y)) }
        x = x + 1
      }
      y = y + 1
    }
    return out
  }

  public sig resize(w: Int, h: Int) -> Image {
    var out = create(w, h, [0, 0, 0, 0])
    var y = 0
    while y < h {
      var x = 0
      while x < w {
        out.put(x, y, this.pixel(x * this.width / w, y * this.height / h))
        x = x + 1
      }
      y = y + 1
    }
    return out
  }

  public sig save(path: String) -> Bool {
    return write(path, this.width, this.height, this.data)
  }
}

public sig create(width: Int, height: Int, rgba: Int[] = [0, 0, 0, 0]) -> Image {
  var d: Int[] = []
  let n = width * height
  var i = 0
  while i < n {
    d.add(rgba[0])
    d.add(rgba[1])
    d.add(rgba[2])
    if len(rgba) > 3 { d.add(rgba[3]) } else { d.add(255) }
    i = i + 1
  }
  return new Image(width, height, d)
}

# Header-only: {width, height}.
public sig info(path: String) {
  let api = new PngApi()
  let image = new ffi.Buffer(104)
  image.set_u32(8, 1)
  if api.begin_read.call([image.address, path]) == 0 { image_error(image, "cannot read '" + path + "'") }
  var result = {"width": image.get_u32(12), "height": image.get_u32(16)}
  api.free_image.call([image.address])
  image.free()
  return result
}

public sig read(path: String) -> Image {
  let api = new PngApi()
  let image = new ffi.Buffer(104)
  image.set_u32(8, 1)
  if api.begin_read.call([image.address, path]) == 0 { image_error(image, "cannot read '" + path + "'") }
  image.set_u32(20, 3)
  let w = image.get_u32(12)
  let h = image.get_u32(16)
  let pixels = new ffi.Buffer(w * h * 4 + 4)
  if api.finish_read.call([image.address, 0, pixels.address, 0, 0]) == 0 {
    image_error(image, "decode failed for '" + path + "'")
  }
  var data: Int[] = pixels.bytes(w * h * 4)
  api.free_image.call([image.address])
  pixels.free()
  image.free()
  return new Image(w, h, data)
}

public sig write(path: String, width: Int, height: Int, data: Int[]) -> Bool {
  if len(data) != width * height * 4 { ffi.fail("png: expected " + str(width * height * 4) + " RGBA bytes, got " + str(len(data))) }
  let api = new PngApi()
  let image = new ffi.Buffer(104)
  image.set_u32(8, 1)
  image.set_u32(12, width)
  image.set_u32(16, height)
  image.set_u32(20, 3)
  let pixels = new ffi.Buffer(len(data) + 4)
  pixels.put(data)
  let ok = api.write_file.call([image.address, path, 0, pixels.address, 0, 0])
  if ok == 0 { image_error(image, "cannot write '" + path + "'") }
  api.free_image.call([image.address])
  pixels.free()
  image.free()
  return true
}
