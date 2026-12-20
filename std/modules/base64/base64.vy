# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package base64

# base64 - RFC 4648 Base64 and Base64URL for byte arrays (Int[]) and text.
#
#   import base64
#   println(base64.encode_text("hello"))        # aGVsbG8=
#   println(base64.decode_text("aGVsbG8="))     # hello
#   println(base64.encode([255, 254]))          # //4=
#   println(base64.encode_url([251, 255]))      # -_8  (no padding by default)

import exception
import ffi

let STD = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
let URL = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

sig encode_with(data: Int[], alphabet: String, pad: Bool) -> String {
  var parts = []
  var i = 0
  let n = len(data)
  while i < n {
    let b0 = data[i]
    var b1 = 0
    var b2 = 0
    if i + 1 < n { b1 = data[i + 1] }
    if i + 2 < n { b2 = data[i + 2] }
    let triple = (b0 << 16) | (b1 << 8) | b2
    var chunk = "" + alphabet[(triple >> 18) & 63] + alphabet[(triple >> 12) & 63]
    if i + 1 < n {
      chunk = chunk + alphabet[(triple >> 6) & 63]
    } else if pad {
      chunk = chunk + "="
    }
    if i + 2 < n {
      chunk = chunk + alphabet[triple & 63]
    } else if pad {
      chunk = chunk + "="
    }
    parts.add(chunk)
    i = i + 3
  }
  return "".join(parts)
}

public sig encode(data: Int[]) -> String { return encode_with(data, STD, true) }
public sig encode_url(data: Int[], pad: Bool = false) -> String { return encode_with(data, URL, pad) }
public sig encode_text(text: String) -> String { return encode(ffi.to_bytes(text)) }

sig index_of_char(c, url: Bool) -> Int {
  if type_name(c) != "char" { return -1 }
  let n = int(c)
  if n >= 65 && n <= 90 { return n - 65 }
  if n >= 97 && n <= 122 { return n - 71 }
  if n >= 48 && n <= 57 { return n + 4 }
  if n == 43 || n == 45 { return 62 }
  if n == 47 || n == 95 { return 63 }
  return -1
}

# Accepts both alphabets, optional padding and embedded whitespace.
public sig decode(text: String) -> Int[] {
  var out: Int[] = []
  var acc = 0
  var bits = 0
  var i = 0
  while i < len(text) {
    let c = text[i]
    i = i + 1
    if type_name(c) == "char" {
      let code = int(c)
      if code == 61 || code == 32 || code == 10 || code == 13 || code == 9 { continue }
    }
    let v = index_of_char(c, false)
    if v < 0 { throw new exception.RuntimeException("base64: invalid character '" + str(c) + "'") }
    acc = ((acc << 6) | v) & 16777215
    bits = bits + 6
    if bits >= 8 {
      bits = bits - 8
      out.add((acc >> bits) & 255)
    }
  }
  return out
}

public sig decode_text(text: String) -> String { return ffi.from_bytes(decode(text)) }
