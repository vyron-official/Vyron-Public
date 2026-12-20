# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

# cffi - raw bindings to the native libffi plugin (std/modules/cffi/native).
#
# Handles are opaque Ints. Prefer the `ffi` module for everyday use: it
# discovers symbols and signatures for you. This module is the low-level layer.
#
# Signature grammar:  result(arg0,arg1,...)
#   types: void bool i8 u8 i16 u16 i32 u32 i64 u64 f32 f64 ptr cstr
#          and the C spellings int, unsigned long, size_t, int32_t, double, ...

native sig open(path: String) -> Int = "cffi.open"
native sig close(library: Int) -> Bool = "cffi.close"
native sig bind(library: Int, symbol: String, signature: String) -> Int = "cffi.bind"
native sig unbind(function: Int) -> Bool = "cffi.unbind"
native sig call(function: Int, arguments) = "cffi.call"
native sig symbols(library: Int) = "cffi.symbols"
native sig has_symbol(library: Int, symbol: String) -> Bool = "cffi.has_symbol"
native sig signature(function: Int) -> String = "cffi.signature"

# Memory
native sig pointer(address: Int, length: Int) -> Int = "cffi.pointer"
native sig alloc(size: Int) -> Int = "cffi.alloc"
native sig free(pointer: Int) -> Bool = "cffi.free"
native sig read(pointer: Int, type_or_field: String, offset: Int) = "cffi.read"
native sig write(pointer: Int, type_or_field: String, value, offset: Int) = "cffi.write"
# Bulk byte transfer: one native call moves a whole Int[] (bytes are Ints 0..255).
native sig read_bytes(pointer: Int, offset: Int, count: Int) = "cffi.read_bytes"
native sig write_bytes(pointer: Int, offset: Int, bytes) -> Int = "cffi.write_bytes"
native sig new_struct(layout: String) -> Int = "cffi.struct"
native sig callback(function_name: String, signature: String) -> Int = "cffi.callback"
native sig sizeof(type_name: String) -> Int = "cffi.sizeof"
native sig alignof(type_name: String) -> Int = "cffi.alignof"

