# encoding

Hex, RFC 3986 percent encoding/decoding, HTML form encoding/decoding, query-string construction, and UTF-8 byte conversion helpers. `utf8_encode` returns an `Int[]` of byte values; `utf8_decode` validates UTF-8 before converting bytes into a Vyron String.

```vy
import encoding
let bytes = encoding.utf8_encode("Vyron ✓")
let text = encoding.utf8_decode(bytes)
let token = encoding.percent_encode("a value/with spaces")
let original = encoding.percent_decode(token)
let form_value = encoding.form_decode("first+second")
let hex = encoding.hex_encode(bytes)
let restored = encoding.hex_decode(hex)
```

`percent_decode` preserves literal `+`; `form_decode` maps `+` to a space, and `form_encode` emits form-style plus signs for spaces. The current C-string bridge cannot preserve embedded NUL (`0x00`) in the resulting Vyron String. `utf8_decode` rejects NUL and invalid/overlong UTF-8, surrogates, and scalars above U+10FFFF. Byte arrays can still contain NUL for binary APIs such as SQLite BLOB, zlib, crypto, and PNG. The native bridge loads the host C runtime; it is independent of the AArch64 third-party library directory.
