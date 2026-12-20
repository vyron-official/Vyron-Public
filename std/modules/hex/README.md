# hex

Hex encoding and number formatting.

```
import hex
```

hex - hexadecimal encoding of byte arrays (Int[]) and text.

  import hex
  println(hex.encode([1, 171, 255]))          # 01abff
  println(hex.decode("01abff"))               # [1, 171, 255]
  println(hex.encode_text("hi"))              # 6869
  println(hex.int_to_hex(255, 4))             # 00ff
  println(hex.hex_to_int("ff"))               # 255

## Public API

- `public sig encode(data: Int[], upper: Bool = false) -> String`
- `public sig decode(text: String) -> Int[]`
- `public sig encode_text(text: String) -> String { return encode(ffi.to_bytes(text)) }`
- `public sig decode_text(hex_text: String) -> String { return ffi.from_bytes(decode(hex_text)) }`
- `public sig int_to_hex(value: Int, width: Int = 1) -> String`
- `public sig hex_to_int(text: String) -> Int`
