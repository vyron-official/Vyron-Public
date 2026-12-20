# base64

Base64 / Base64URL encoding.

```
import base64
```

base64 - RFC 4648 Base64 and Base64URL for byte arrays (Int[]) and text.

  import base64
  println(base64.encode_text("hello"))        # aGVsbG8=
  println(base64.decode_text("aGVsbG8="))     # hello
  println(base64.encode([255, 254]))          # //4=
  println(base64.encode_url([251, 255]))      # -_8  (no padding by default)

## Public API

- `public sig encode(data: Int[]) -> String { return encode_with(data, STD, true) }`
- `public sig encode_url(data: Int[], pad: Bool = false) -> String { return encode_with(data, URL, pad) }`
- `public sig encode_text(text: String) -> String { return encode(ffi.to_bytes(text)) }`
- `public sig decode(text: String) -> Int[]`
- `public sig decode_text(text: String) -> String { return ffi.from_bytes(decode(text)) }`
