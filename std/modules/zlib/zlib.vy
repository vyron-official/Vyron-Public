# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package zlib

# zlib - compression and checksums through the staged libz.so (via ffi/cffi).
#
#   import zlib
#   let packed = zlib.compress("hello hello hello")     # Int[] (bytes)
#   println(zlib.decompress(packed))                      # hello hello hello
#   println(zlib.crc32("hello"))                          # 907060870
#   zlib.gzip_write("a.txt.gz", "text")                   # real .gz file
#   println(zlib.gzip_read("a.txt.gz"))
#
# Binary data is an Int[] of bytes; text goes in/out as String.

import ffi
import cffi
import exception

public const BEST_SPEED: Int = 1
public const BEST_COMPRESSION: Int = 9
public const DEFAULT_LEVEL: Int = -1

class ZlibApi {
  public var lib: ffi.Library
  public var deflate_init: ffi.Func
  public var deflate_fn: ffi.Func
  public var deflate_end: ffi.Func
  public var deflate_bound: ffi.Func
  public var inflate_init: ffi.Func
  public var inflate_fn: ffi.Func
  public var inflate_end: ffi.Func

  init() {
    this.lib = ffi.find(["libz.so", "libz.so.1", "libz.1.dylib"])
    this.deflate_init = this.lib.bind("deflateInit2_", "i32(ptr,i32,i32,i32,i32,i32,cstr,i32)")
    this.deflate_fn = this.lib.bind("deflate", "i32(ptr,i32)")
    this.deflate_end = this.lib.bind("deflateEnd", "i32(ptr)")
    this.deflate_bound = this.lib.bind("deflateBound", "u64(ptr,u64)")
    this.inflate_init = this.lib.bind("inflateInit2_", "i32(ptr,i32,cstr,i32)")
    this.inflate_fn = this.lib.bind("inflate", "i32(ptr,i32)")
    this.inflate_end = this.lib.bind("inflateEnd", "i32(ptr)")
  }

  public sig version() -> String {
    return this.lib.bind("zlibVersion", "cstr()").call([])
  }
}

public sig version() -> String {
  return new ZlibApi().version()
}

# --- checksums ---------------------------------------------------------------
public sig crc32(text: String, start: Int = 0) -> Int {
  let f = new ZlibApi().lib.bind("crc32", "u64(u64,cstr,u32)")
  return f.call([start, text, ffi.byte_length(text)])
}

public sig crc32_bytes(data: Int[], start: Int = 0) -> Int {
  let f = new ZlibApi().lib.bind("crc32", "u64(u64,ptr,u32)")
  let buffer = ffi.buffer_of(data)
  let result = f.call([start, buffer.address, len(data)])
  buffer.free()
  return result
}

public sig adler32(text: String, start: Int = 1) -> Int {
  let f = new ZlibApi().lib.bind("adler32", "u64(u64,cstr,u32)")
  return f.call([start, text, ffi.byte_length(text)])
}

public sig adler32_bytes(data: Int[], start: Int = 1) -> Int {
  let f = new ZlibApi().lib.bind("adler32", "u64(u64,ptr,u32)")
  let buffer = ffi.buffer_of(data)
  let result = f.call([start, buffer.address, len(data)])
  buffer.free()
  return result
}

# --- core: deflate / inflate over a z_stream ---------------------------------
# z_stream (64-bit): next_in 0, avail_in 8, total_in 16, next_out 24,
# avail_out 32, total_out 40, ..., sizeof == 112.
# window_bits: 15 = zlib, 31 = gzip, -15 = raw deflate.
public sig deflate_bytes(data: Int[], level: Int = -1, window_bits: Int = 15) -> Int[] {
  let z = new ZlibApi()
  let strm = new ffi.Buffer(112)
  var rc = z.deflate_init.call([strm.address, level, 8, window_bits, 8, 0, z.version(), 112])
  if rc != 0 { ffi.fail("zlib: deflateInit2 failed (" + str(rc) + ")") }
  let input = ffi.buffer_of(data)
  let n = len(data)
  let bound = z.deflate_bound.call([strm.address, n]) + 64
  let output = new ffi.Buffer(bound)
  strm.set_ptr(0, input.raw)
  strm.set_u32(8, n)
  strm.set_ptr(24, output.raw)
  strm.set_u32(32, bound)
  rc = z.deflate_fn.call([strm.address, 4])
  if rc != 1 {
    z.deflate_end.call([strm.address])
    ffi.fail("zlib: deflate failed (" + str(rc) + ")")
  }
  let produced = strm.get_u64(40)
  var result = output.bytes(produced)
  z.deflate_end.call([strm.address])
  input.free()
  output.free()
  strm.free()
  return result
}

public sig inflate_bytes(data: Int[], window_bits: Int = 15) -> Int[] {
  let z = new ZlibApi()
  let strm = new ffi.Buffer(112)
  var rc = z.inflate_init.call([strm.address, window_bits, z.version(), 112])
  if rc != 0 { ffi.fail("zlib: inflateInit2 failed (" + str(rc) + ")") }
  let input = ffi.buffer_of(data)
  strm.set_ptr(0, input.raw)
  strm.set_u32(8, len(data))
  let chunk = 65536
  let output = new ffi.Buffer(chunk)
  var result: Int[] = []
  var done = false
  while !done {
    strm.set_ptr(24, output.raw)
    strm.set_u32(32, chunk)
    rc = z.inflate_fn.call([strm.address, 0])
    let produced = chunk - strm.get_u32(32)
    for byte in output.bytes(produced) { result.add(byte) }
    if rc == 1 {
      done = true
    } else if rc != 0 {
      z.inflate_end.call([strm.address])
      if rc == -5 && produced == 0 { ffi.fail("zlib: truncated or incomplete compressed data") }
      if rc == -3 { ffi.fail("zlib: corrupt compressed data") }
      ffi.fail("zlib: inflate failed (" + str(rc) + ")")
    }
  }
  z.inflate_end.call([strm.address])
  input.free()
  output.free()
  strm.free()
  return result
}

# --- text/bytes convenience ---------------------------------------------------
public sig compress(text: String, level: Int = -1) -> Int[] {
  return deflate_bytes(ffi.to_bytes(text), level, 15)
}

public sig decompress(data: Int[]) -> String {
  return ffi.from_bytes(inflate_bytes(data, 15))
}

public sig compress_bytes(data: Int[], level: Int = -1) -> Int[] {
  return deflate_bytes(data, level, 15)
}

public sig decompress_bytes(data: Int[]) -> Int[] {
  return inflate_bytes(data, 15)
}

public sig gzip(data: Int[], level: Int = -1) -> Int[] {
  return deflate_bytes(data, level, 31)
}

public sig gunzip(data: Int[]) -> Int[] {
  return inflate_bytes(data, 31)
}

public sig deflate_raw(data: Int[], level: Int = -1) -> Int[] {
  return deflate_bytes(data, level, -15)
}

public sig inflate_raw(data: Int[]) -> Int[] {
  return inflate_bytes(data, -15)
}

# Compressed size / original size (smaller is better).
public sig ratio(text: String) -> Float {
  let n = ffi.byte_length(text)
  if n == 0 { return 1.0 }
  return float(len(compress(text))) / float(n)
}

# --- .gz files ---------------------------------------------------------------
public sig gzip_write(path: String, text: String, level: Int = 6) -> Bool {
  let lib = new ZlibApi().lib
  let open = lib.bind("gzopen", "ptr(cstr,cstr)")
  let write = lib.bind("gzwrite", "i32(ptr,cstr,u32)")
  let close = lib.bind("gzclose", "i32(ptr)")
  let file = open.call([path, "wb" + str(level)])
  if file == 0 { ffi.fail("zlib: cannot open '" + path + "' for writing") }
  let n = ffi.byte_length(text)
  let written = write.call([file, text, n])
  close.call([file])
  if written != n { ffi.fail("zlib: short write to '" + path + "'") }
  return true
}

public sig gzip_read(path: String) -> String {
  let lib = new ZlibApi().lib
  let open = lib.bind("gzopen", "ptr(cstr,cstr)")
  let read = lib.bind("gzread", "i32(ptr,ptr,u32)")
  let close = lib.bind("gzclose", "i32(ptr)")
  let file = open.call([path, "rb"])
  if file == 0 { ffi.fail("zlib: cannot open '" + path + "' for reading") }
  let chunk = 65536
  let buffer = new ffi.Buffer(chunk + 1)
  var out = ""
  var n = read.call([file, buffer.address, chunk])
  while n > 0 {
    buffer.set(n, 0)
    out = out + buffer.text()
    n = read.call([file, buffer.address, chunk])
  }
  close.call([file])
  buffer.free()
  if n < 0 { ffi.fail("zlib: read error in '" + path + "'") }
  return out
}
