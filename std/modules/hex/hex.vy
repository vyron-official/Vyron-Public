# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package hex

# hex - hexadecimal encoding of byte arrays (Int[]) and text.
#
#   import hex
#   println(hex.encode([1, 171, 255]))          # 01abff
#   println(hex.decode("01abff"))               # [1, 171, 255]
#   println(hex.encode_text("hi"))              # 6869
#   println(hex.int_to_hex(255, 4))             # 00ff
#   println(hex.hex_to_int("ff"))               # 255

import exception
import ffi

public sig encode(data: Int[], upper: Bool = false) -> String {
  var digits = "0123456789abcdef"
  if upper { digits = "0123456789ABCDEF" }
  var parts = []
  for b in data {
    parts.add("" + digits[(b >> 4) & 15] + digits[b & 15])
  }
  return "".join(parts)
}

sig nibble(c) -> Int {
  if type_name(c) != "char" { return -1 }
  let n = int(c)
  if n >= 48 && n <= 57 { return n - 48 }
  if n >= 97 && n <= 102 { return n - 87 }
  if n >= 65 && n <= 70 { return n - 55 }
  return -1
}

public sig decode(text: String) -> Int[] {
  var clean = text.replace(" ", "").replace(":", "")
  if len(clean) % 2 != 0 { throw new exception.RuntimeException("hex: odd number of digits") }
  var out: Int[] = []
  var i = 0
  while i < len(clean) {
    let hi = nibble(clean[i])
    let lo = nibble(clean[i + 1])
    if hi < 0 || lo < 0 { throw new exception.RuntimeException("hex: invalid digit near position " + str(i)) }
    out.add(hi * 16 + lo)
    i = i + 2
  }
  return out
}

public sig encode_text(text: String) -> String { return encode(ffi.to_bytes(text)) }
public sig decode_text(hex_text: String) -> String { return ffi.from_bytes(decode(hex_text)) }

public sig int_to_hex(value: Int, width: Int = 1) -> String {
  let digits = "0123456789abcdef"
  var n = value
  var out = ""
  if n == 0 { out = "0" }
  while n > 0 {
    out = "" + digits[n & 15] + out
    n = n >> 4
  }
  while len(out) < width { out = "0" + out }
  return out
}

public sig hex_to_int(text: String) -> Int {
  var t = text
  if t.starts_with("0x") || t.starts_with("0X") { t = t.slice(2, len(t)) }
  var n = 0
  var i = 0
  while i < len(t) {
    let d = nibble(t[i])
    if d < 0 { throw new exception.RuntimeException("hex: invalid digit '" + str(t[i]) + "'") }
    n = n * 16 + d
    i = i + 1
  }
  return n
}
