# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package encoding
import exception

import cffi
import os

# Hex helpers, UTF-8 conversion, and RFC 3986 percent encoding. Vyron Strings
# already store UTF-8; CFFI is used to expose their exact bytes safely.

public const HEX_DIGITS: String = "0123456789abcdef"
private const ASCII_PRINTABLE: String = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"

public sig hex_encode(data: Int[]) -> String {
  var output = ""
  for value in data {
    if value < 0 || value > 255 { throw new exception.TypeException("hex_encode expects byte values in 0..255")}
    output = output + HEX_DIGITS[value / 16] + HEX_DIGITS[value % 16]
  }
  return output
}

public sig hex_decode(text: String) -> Int[] {
  if len(text) % 2 != 0 { throw new exception.ArgumentException("hex_decode requires an even number of characters")}
  var output = []
  var i = 0
  while i < len(text) {
    let high = __hex_value(str(text[i]))
    let low = __hex_value(str(text[i + 1]))
    if high < 0 || low < 0 { throw new exception.ArgumentException("hex_decode encountered a non-hexadecimal character")}
    output.add(high * 16 + low)
    i = i + 2
  }
  return output
}

private sig __hex_value(ch: String) -> Int {
  return HEX_DIGITS.index_of(ch.lower())
}

public sig percent_encode(value: String) -> String {
  let bytes = utf8_encode(value)
  var output = ""
  for byte in bytes {
    if (byte >= 65 && byte <= 90) || (byte >= 97 && byte <= 122) ||
       (byte >= 48 && byte <= 57) || byte == 45 || byte == 46 || byte == 95 || byte == 126 {
      output = output + ASCII_PRINTABLE[byte - 32]
    } else {
      output = output + "%" + str(HEX_DIGITS[byte / 16]).upper() + str(HEX_DIGITS[byte % 16]).upper()
    }
  }
  return output
}

# RFC 3986 decoding: '+' is preserved as a literal plus sign.
public sig percent_decode(value: String) -> String {
  return __percent_decode(value, false)
}

# application/x-www-form-urlencoded decoding: '+' represents a space.
public sig form_decode(value: String) -> String {
  return __percent_decode(value, true)
}

public sig form_encode(value: String) -> String {
  return percent_encode(value).replace("%20", "+")
}

private sig __percent_decode(value: String, plus_as_space: Bool) -> String {
  var bytes = []
  var i = 0
  while i < len(value) {
    let ch = str(value[i])
    if ch == "+" && plus_as_space {
      bytes.add(32)
      i = i + 1
    } else if ch == "%" {
      if i + 2 >= len(value) { throw new exception.ArgumentException("percent_decode found an incomplete escape")}
      let high = __hex_value(str(value[i + 1]))
      let low = __hex_value(str(value[i + 2]))
      if high < 0 || low < 0 { throw new exception.ArgumentException("percent_decode found an invalid escape")}
      bytes.add(high * 16 + low)
      i = i + 3
    } else {
      let encoded = utf8_encode(ch)
      for byte in encoded { bytes.add(byte) }
      i = i + 1
    }
  }
  return utf8_decode(bytes)
}

public sig query_encode(values: Any) -> String {
  var output = ""
  let keys = values.keys()
  for i in range(len(keys)) {
    if i > 0 { output = output + "&" }
    let key = str(keys[i])
    output = output + percent_encode(key) + "=" + percent_encode(str(values[key]))
  }
  return output
}

# A String already stores UTF-8. Duplicate it through libc and read the exact
# bytes instead of converting String[i] to Char (multi-byte String indexing is
# represented as a one-character String in Vyron).
public sig utf8_encode(value: String) -> Int[] {
  if value == "" { return [] }
  __ensure_string_bridge()
  let raw = cffi.call(__strdup_string, [value])
  if raw == 0 { throw new exception.RuntimeException("could not allocate UTF-8 byte bridge")}
  let size = cffi.call(__strlen, [raw])
  let pointer = cffi.pointer(raw, size)
  var output = []
  for i in range(size) { output.add(cffi.read(pointer, "u8", i)) }
  cffi.free(pointer)
  cffi.call(__free, [raw])
  return output
}

private var __libc: Int = 0
private var __strdup_string: Int = 0
private var __strdup_pointer: Int = 0
private var __strlen: Int = 0
private var __free: Int = 0

private sig __ensure_string_bridge() -> Void {
  if __libc != 0 { return null }
  var library_name = "libc.so.6"
  let platform = os.platform()
  if platform == "android" { library_name = "libc.so" }
  else if platform == "macos" { library_name = "libSystem.B.dylib" }
  else if platform == "windows" { library_name = "msvcrt.dll" }
  __libc = cffi.open(library_name)
  __strdup_string = cffi.bind(__libc, "strdup", "ptr(cstr)")
  __strdup_pointer = cffi.bind(__libc, "strdup", "ptr(ptr)")
  __strlen = cffi.bind(__libc, "strlen", "size_t(ptr)")
  __free = cffi.bind(__libc, "free", "void(ptr)")
}

# Converts UTF-8 bytes to a Vyron String. Embedded NUL bytes are rejected
# because the available CFFI string bridge uses a NUL-terminated C string.
public sig utf8_decode(data: Int[]) -> String {
  if len(data) == 0 { return "" }
  var i = 0
  while i < len(data) {
    let first = data[i]
    if first < 0 || first > 255 || first == 0 {
      throw new exception.TypeException("utf8_decode expects non-NUL UTF-8 bytes in 0..255")    }
    if first <= 127 {
      i = i + 1
    } else if first >= 194 && first <= 223 {
      if i + 1 >= len(data) || __continuation(data[i + 1]) == false { throw new exception.ArgumentException("invalid UTF-8 sequence")}
      i = i + 2
    } else if first >= 224 && first <= 239 {
      if i + 2 >= len(data) { throw new exception.ArgumentException("truncated UTF-8 sequence")}
      let second = data[i + 1]
      if __continuation(second) == false || __continuation(data[i + 2]) == false { throw new exception.ArgumentException("invalid UTF-8 continuation byte")}
      if first == 224 && second < 160 { throw new exception.ArgumentException("overlong UTF-8 sequence")}
      if first == 237 && second >= 160 { throw new exception.ArgumentException("UTF-8 surrogate encoding is invalid")}
      i = i + 3
    } else if first >= 240 && first <= 244 {
      if i + 3 >= len(data) { throw new exception.ArgumentException("truncated UTF-8 sequence")}
      let second = data[i + 1]
      if __continuation(second) == false || __continuation(data[i + 2]) == false || __continuation(data[i + 3]) == false {
        throw new exception.ArgumentException("invalid UTF-8 continuation byte")      }
      if first == 240 && second < 144 { throw new exception.ArgumentException("overlong UTF-8 sequence")}
      if first == 244 && second > 143 { throw new exception.ArgumentException("UTF-8 code point exceeds U+10FFFF")}
      i = i + 4
    } else {
      throw new exception.ArgumentException("invalid UTF-8 leading byte")    }
  }

  __ensure_string_bridge()
  let buffer = cffi.alloc(len(data) + 1)
  for j in range(len(data)) { cffi.write(buffer, "u8", data[j], j) }
  cffi.write(buffer, "u8", 0, len(data))
  let raw = cffi.call(__strdup_pointer, [buffer])
  cffi.free(buffer)
  if raw == 0 { throw new exception.RuntimeException("could not allocate UTF-8 string bridge")}
  let cell = cffi.alloc(cffi.sizeof("ptr"))
  cffi.write(cell, "ptr", raw, 0)
  let result = cffi.read(cell, "cstr", 0)
  cffi.call(__free, [raw])
  cffi.free(cell)
  return result
}

private sig __continuation(value: Int) -> Bool {
  return value >= 128 && value <= 191
}
