# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package ffi

# ffi - friendly layer over the low-level `cffi` module.
#
#   import ffi
#   let lib = ffi.find(["libz.so", "libz.so.1"])     # staged std/native first, then system
#   let crc = lib.bind("crc32", "u64(u64,ptr,u32)")
#   println(crc.call([0, 0, 0]))
#
# Signature grammar: result(arg,...)  with types
#   void bool i8 u8 i16 u16 i32 u32 i64 u64 f32 f64 ptr cstr (+ C names: int, long, size_t ...)
# Byte data is always an Int[] of 0..255.  Text crosses the boundary as `cstr`.

import cffi
import os
import exception

public sig fail(message: String) {
  throw new exception.RuntimeException(message)
}

# --- libc helpers -----------------------------------------------------------
# Each try/catch lives in its own tiny function: a caught error inside a loop body corrupts the
# frame on some builds (Termux: "OP_ITER_NEXT requires an iterator" / "Local variable slot out of bounds").
sig try_open(name: String) -> Int {
  var handle = -1
  try {
    handle = cffi.open(name)
  } catch _ {
    handle = -1
  }
  return handle
}

public sig libc() -> Int {
  # Android/Termux (bionic) ships libc.so only: try it first there so no failed open is ever caught.
  var names = ["libc.so.6", "libc.so", "libc.dylib", "libSystem.B.dylib"]
  if os.env("ANDROID_ROOT") != null || os.env("TERMUX_VERSION") != null {
    names = ["libc.so", "libc.so.6", "libc.dylib", "libSystem.B.dylib"]
  }
  var i = 0
  while i < len(names) {
    let handle = try_open(names[i])
    if handle != -1 { return handle }
    i = i + 1
  }
  fail("ffi: cannot open the C library")
}

public sig exists(path: String) -> Bool {
  let access = cffi.bind(libc(), "access", "i32(cstr,i32)")
  let result = cffi.call(access, [path, 0])
  cffi.unbind(access)
  return result == 0
}

public sig dirname(path: String) -> String {
  let i = path.last_index_of("/")
  if i < 0 { return "." }
  if i == 0 { return "/" }
  return path.slice(0, i)
}

# --- locating the standard library and staged native libraries -------------
public sig std_roots() -> String[] {
  var roots: String[] = []
  for name in ["VYRON_STDLIB_ROOT", "VYRON_STDLIB"] {
    let value = os.env(name)
    if value != null && value != "" { roots.add(value) }
  }
  let exe = os.executable()
  if exe != null {
    let bin = dirname(str(exe))
    let prefix = dirname(bin)
    roots.add(prefix + "/std")
    roots.add(prefix + "/share/vyron/std")
    roots.add(bin + "/std")
  }
  roots.add(os.cwd() + "/std")
  return roots
}

public sig native_dirs() -> String[] {
  var dirs: String[] = []
  let extra = os.env("VYRON_FFI_PATH")
  if extra != null && extra != "" {
    for part in extra.split(":") {
      if part != "" { dirs.add(part) }
    }
  }
  for root in std_roots() {
    for arch in ["aarch64", "x86_64", "arm64", "armv7", "arm", "i686"] {
      let dir = root + "/native/" + arch
      if exists(dir) { dirs.add(dir) }
    }
  }
  return dirs
}

# --- libraries and functions ------------------------------------------------
public class Func {
  public var handle: Int = 0
  public var name: String = ""
  public var signature: String = ""

  init(handle: Int, name: String, signature: String) {
    this.handle = handle
    this.name = name
    this.signature = signature
  }

  public sig call(args: Any[] = []) {
    return cffi.call(this.handle, args)
  }
}

public class Library {
  public var handle: Int = 0
  public var path: String = ""

  init(path: String) {
    this.path = path
    this.handle = cffi.open(path)
  }

  public sig bind(symbol: String, signature: String) -> Func {
    return new Func(cffi.bind(this.handle, symbol, signature), symbol, signature)
  }

  public sig has(symbol: String) -> Bool {
    return cffi.has_symbol(this.handle, symbol)
  }

  public sig symbols() {
    return cffi.symbols(this.handle)
  }

  public sig close() -> Bool {
    return cffi.close(this.handle)
  }
}

# Open an explicit path or system library name.
public sig open(path: String) -> Library {
  return new Library(path)
}

sig try_library(path: String) {
  var lib = null
  try {
    lib = new Library(path)
  } catch _ {
    lib = null
  }
  return lib
}

# Try each name: staged std/native/<arch>/ copy first, then the system loader.
public sig find(names: String[]) -> Library {
  let dirs = native_dirs()
  var tried: String[] = []
  var found = null
  var ni = 0
  while ni < len(names) {
    var di = 0
    while di < len(dirs) {
      let full = dirs[di] + "/" + names[ni]
      if exists(full) {
        found = try_library(full)
        if found != null { return found }
        tried.add(full)
      }
      di = di + 1
    }
    ni = ni + 1
  }
  ni = 0
  while ni < len(names) {
    found = try_library(names[ni])
    if found != null { return found }
    tried.add(names[ni])
    ni = ni + 1
  }
  fail("ffi: cannot load any of [" + ",".join(tried) + "]; set VYRON_FFI_PATH to a directory holding the library")
}

# --- raw memory -------------------------------------------------------------
sig ffi_rethrow(e) { throw e }

public class Buffer {
  public var address: Int = 0
  public var size: Int = 0
  # `address` is a checked cffi handle (pass it as a `ptr` argument).
  # `raw` is the real machine address (store THIS inside C structs).
  public var raw: Int = 0

  init(size: Int) {
    this.size = size
    this.address = cffi.alloc(size)
    let lib = libc()
    let memset = cffi.bind(lib, "memset", "ptr(ptr,i32,u64)")
    this.raw = cffi.call(memset, [this.address, 0, size])
    cffi.unbind(memset)
  }

  public sig get(index: Int) -> Int { return cffi.read(this.address, "u8", index) }
  public sig set(index: Int, value: Int) { cffi.write(this.address, "u8", value & 255, index) }
  public sig get_u32(offset: Int) -> Int { return cffi.read(this.address, "u32", offset) }
  public sig set_u32(offset: Int, value: Int) { cffi.write(this.address, "u32", value, offset) }
  public sig get_u64(offset: Int) -> Int { return cffi.read(this.address, "u64", offset) }
  public sig set_u64(offset: Int, value: Int) { cffi.write(this.address, "u64", value, offset) }
  public sig get_ptr(offset: Int) -> Int { return cffi.read(this.address, "ptr", offset) }
  public sig set_ptr(offset: Int, value: Int) { cffi.write(this.address, "ptr", value, offset) }

  # Write bytes: ONE native call for the whole array (cffi.write_bytes).
  # Throws if an element is not an Int in 0..255 or the data does not fit.
  # If the loaded cffi native predates read_bytes/write_bytes (not yet rebuilt),
  # it transparently falls back to one native call per byte.
  public sig put(data: Int[], offset: Int = 0) {
    try {
      cffi.write_bytes(this.address, offset, data)
    } catch e {
      if e.message.contains("cffi.write_bytes") { ffi_rethrow(e) }
      var i = 0
      while i < len(data) {
        this.set(offset + i, data[i])
        i = i + 1
      }
    }
  }

  # Read `count` bytes starting at `offset`: ONE native call (cffi.read_bytes).
  public sig bytes(count: Int, offset: Int = 0) -> Int[] {
    try {
      return cffi.read_bytes(this.address, offset, count)
    } catch e {
      if e.message.contains("cffi.read_bytes") { ffi_rethrow(e) }
      var out: Int[] = []
      var i = 0
      while i < count {
        out.add(this.get(offset + i))
        i = i + 1
      }
      return out
    }
  }

  # NUL-terminated text starting at `offset`.
  public sig text(offset: Int = 0) -> String {
    return cstring(this.address + 0, offset)
  }

  public sig free() -> Bool { return cffi.free(this.address) }
}

# Text at a raw address (or Buffer handle) up to the first NUL.
public sig cstring(address: Int, offset: Int = 0) -> String {
  let lib = libc()
  let strstr = cffi.bind(lib, "strstr", "cstr(ptr,cstr)")
  let result = cffi.call(strstr, [address, ""])
  cffi.unbind(strstr)
  return result
}

# Byte length of a String's UTF-8 form.
public sig byte_length(text: String) -> Int {
  let strlen = cffi.bind(libc(), "strlen", "u64(cstr)")
  let n = cffi.call(strlen, [text])
  cffi.unbind(strlen)
  return n
}

public sig to_bytes(text: String) -> Int[] {
  let n = byte_length(text)
  let buffer = new Buffer(n + 1)
  let memcpy = cffi.bind(libc(), "memcpy", "ptr(ptr,cstr,u64)")
  cffi.call(memcpy, [buffer.address, text, n])
  cffi.unbind(memcpy)
  var out = buffer.bytes(n)
  buffer.free()
  return out
}

# Bytes -> text. Stops at the first 0 byte (use bytes directly for binary data).
public sig from_bytes(data: Int[]) -> String {
  let buffer = new Buffer(len(data) + 1)
  buffer.put(data)
  let text = cstring(buffer.address)
  buffer.free()
  return text
}

# Convenience: allocate a Buffer holding `data`.
public sig buffer_of(data: Int[]) -> Buffer {
  let buffer = new Buffer(len(data) + 1)
  buffer.put(data)
  return buffer
}

public sig sizeof(type_name: String) -> Int { return cffi.sizeof(type_name) }

public sig hex(data: Int[]) -> String {
  let digits = "0123456789abcdef"
  var out = ""
  for b in data {
    out = out + digits[(b >> 4) & 15] + digits[b & 15]
  }
  return out
}

# --- reading C-owned memory at a raw address ----------------------------------
# Read a pointer / u32 / u8 stored at `address + offset` in memory C gave us.
public sig peek_ptr(address: Int, offset: Int = 0) -> Int {
  let view = cffi.pointer(address, offset + cffi.sizeof("ptr"))
  return cffi.read(view, "ptr", offset)
}

public sig peek_u32(address: Int, offset: Int = 0) -> Int {
  let view = cffi.pointer(address, offset + 4)
  return cffi.read(view, "u32", offset)
}

public sig peek_u8(address: Int, offset: Int = 0) -> Int {
  let view = cffi.pointer(address, offset + 1)
  return cffi.read(view, "u8", offset)
}

# --- whole-file byte IO (libc stdio) -------------------------------------------
public sig read_file_bytes(path: String) -> Int[] {
  let c = libc()
  let fopen = cffi.bind(c, "fopen", "ptr(cstr,cstr)")
  let fread = cffi.bind(c, "fread", "u64(ptr,u64,u64,ptr)")
  let fclose = cffi.bind(c, "fclose", "i32(ptr)")
  let fp = cffi.call(fopen, [path, "rb"])
  if fp == 0 { fail("ffi: cannot open '" + path + "' for reading") }
  let chunk = 65536
  let buffer = new Buffer(chunk)
  var out: Int[] = []
  var n = cffi.call(fread, [buffer.address, 1, chunk, fp])
  while n > 0 {
    out.extend(cffi.read_bytes(buffer.address, 0, n))
    n = cffi.call(fread, [buffer.address, 1, chunk, fp])
  }
  cffi.call(fclose, [fp])
  buffer.free()
  return out
}

public sig write_file_bytes(path: String, data: Int[]) -> Bool {
  let c = libc()
  let fopen = cffi.bind(c, "fopen", "ptr(cstr,cstr)")
  let fwrite = cffi.bind(c, "fwrite", "u64(ptr,u64,u64,ptr)")
  let fclose = cffi.bind(c, "fclose", "i32(ptr)")
  let fp = cffi.call(fopen, [path, "wb"])
  if fp == 0 { fail("ffi: cannot open '" + path + "' for writing") }
  let buffer = buffer_of(data)
  let n = cffi.call(fwrite, [buffer.address, 1, len(data), fp])
  cffi.call(fclose, [fp])
  buffer.free()
  if n != len(data) { fail("ffi: short write to '" + path + "'") }
  return true
}
