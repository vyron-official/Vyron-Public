# zlib

Compression (zlib/gzip/raw deflate), CRC32/Adler32 and .gz files via libz.

```
import zlib
```

zlib - compression and checksums through the staged libz.so (via ffi/cffi).

  import zlib
  let packed = zlib.compress("hello hello hello")     # Int[] (bytes)
  println(zlib.decompress(packed))                      # hello hello hello
  println(zlib.crc32("hello"))                          # 907060870
  zlib.gzip_write("a.txt.gz", "text")                   # real .gz file
  println(zlib.gzip_read("a.txt.gz"))

Binary data is an Int[] of bytes; text goes in/out as String.

## Public API

- `public const BEST_SPEED: Int`
- `public const BEST_COMPRESSION: Int`
- `public const DEFAULT_LEVEL: Int`
- `public sig version() -> String`
- `public sig crc32(text: String, start: Int = 0) -> Int`
- `public sig crc32_bytes(data: Int[], start: Int = 0) -> Int`
- `public sig adler32(text: String, start: Int = 1) -> Int`
- `public sig adler32_bytes(data: Int[], start: Int = 1) -> Int`
- `public sig deflate_bytes(data: Int[], level: Int = -1, window_bits: Int = 15) -> Int[]`
- `public sig inflate_bytes(data: Int[], window_bits: Int = 15) -> Int[]`
- `public sig compress(text: String, level: Int = -1) -> Int[]`
- `public sig decompress(data: Int[]) -> String`
- `public sig compress_bytes(data: Int[], level: Int = -1) -> Int[]`
- `public sig decompress_bytes(data: Int[]) -> Int[]`
- `public sig gzip(data: Int[], level: Int = -1) -> Int[]`
- `public sig gunzip(data: Int[]) -> Int[]`
- `public sig deflate_raw(data: Int[], level: Int = -1) -> Int[]`
- `public sig inflate_raw(data: Int[]) -> Int[]`
- `public sig ratio(text: String) -> Float`
- `public sig gzip_write(path: String, text: String, level: Int = 6) -> Bool`
- `public sig gzip_read(path: String) -> String`
