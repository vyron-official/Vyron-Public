# ffi

Friendly layer over cffi: locate and load native libraries, bind functions, raw memory buffers, byte/text conversion, file bytes.

```
import ffi
```

ffi - friendly layer over the low-level `cffi` module.

  import ffi
  let lib = ffi.find(["libz.so", "libz.so.1"])     # staged std/native first, then system
  let crc = lib.bind("crc32", "u64(u64,ptr,u32)")
  println(crc.call([0, 0, 0]))

Signature grammar: result(arg,...)  with types
  void bool i8 u8 i16 u16 i32 u32 i64 u64 f32 f64 ptr cstr (+ C names: int, long, size_t ...)
Byte data is always an Int[] of 0..255.  Text crosses the boundary as `cstr`.

## Public API

- `public sig fail(message: String)`
- `public sig libc() -> Int`
- `public sig exists(path: String) -> Bool`
- `public sig dirname(path: String) -> String`
- `public sig std_roots() -> String[]`
- `public sig native_dirs() -> String[]`
- `public class Func`
- `public class Library`
- `public sig open(path: String) -> Library`
- `public sig find(names: String[]) -> Library`
- `public class Buffer`
- `public sig cstring(address: Int, offset: Int = 0) -> String`
- `public sig byte_length(text: String) -> Int`
- `public sig to_bytes(text: String) -> Int[]`
- `public sig from_bytes(data: Int[]) -> String`
- `public sig buffer_of(data: Int[]) -> Buffer`
- `public sig sizeof(type_name: String) -> Int { return cffi.sizeof(type_name) }`
- `public sig hex(data: Int[]) -> String`
- `public sig peek_ptr(address: Int, offset: Int = 0) -> Int`
- `public sig peek_u32(address: Int, offset: Int = 0) -> Int`
- `public sig peek_u8(address: Int, offset: Int = 0) -> Int`
- `public sig read_file_bytes(path: String) -> Int[]`
- `public sig write_file_bytes(path: String, data: Int[]) -> Bool`
