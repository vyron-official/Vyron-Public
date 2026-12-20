# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package uuid

# uuid - RFC 4122 version-4 UUIDs from OpenSSL's secure random.
#
#   import uuid
#   println(uuid.v4())              # 3b241101-e2bb-4255-8caf-4136c566a962
#   println(uuid.is_valid("..."))
#   println(uuid.compact())         # 32 hex chars

import openssl
import ffi

public sig v4() -> String {
  var b = openssl.random_bytes(16)
  b[6] = (b[6] & 15) | 64
  b[8] = (b[8] & 63) | 128
  let h = ffi.hex(b)
  return h.slice(0, 8) + "-" + h.slice(8, 12) + "-" + h.slice(12, 16) + "-" + h.slice(16, 20) + "-" + h.slice(20, 32)
}

public sig compact() -> String {
  return v4().replace("-", "")
}

public sig is_valid(text: String) -> Bool {
  if len(text) != 36 { return false }
  let digits = "0123456789abcdefABCDEF"
  var i = 0
  while i < 36 {
    let c = text[i]
    if i == 8 || i == 13 || i == 18 || i == 23 {
      if type_name(c) != "char" || int(c) != 45 { return false }
    } else if type_name(c) != "char" || !digits.contains(str(c)) {
      return false
    }
    i = i + 1
  }
  return true
}
