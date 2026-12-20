# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package json

# json - JSON parser and writer in pure Vyron.
#
#   import json
#   let data = json.parse("{\"name\": \"vy\", \"tags\": [1, 2.5, true, null]}")
#   println(data["name"])
#   println(json.stringify(data))              # compact
#   println(json.pretty(data))                 # 2-space indent
#   let value = json.load("config.json")       # parse a file
#   json.save("out.json", data, 2)             # write a file
#
# Mapping: object <-> Dict, array <-> Array, number <-> Int/Float,
# true/false <-> Bool, null <-> null, string <-> String.
# Errors throw RuntimeException("json: ... at line L, column C").

import exception
import file
import map

sig code_of(c) -> Int {
  if type_name(c) == "char" { return int(c) }
  return 256
}

class JsonReader {
  public var src: String = ""
  public var n: Int = 0
  public var pos: Int = 0

  init(text: String) {
    this.src = text
    this.n = len(text)
  }

  public sig fail(message: String) {
    var line = 1
    var col = 1
    var i = 0
    while i < this.pos && i < this.n {
      if code_of(this.src[i]) == 10 {
        line = line + 1
        col = 1
      } else {
        col = col + 1
      }
      i = i + 1
    }
    throw new exception.RuntimeException("json: " + message + " at line " + str(line) + ", column " + str(col))
  }

  public sig skip() {
    while this.pos < this.n {
      let c = code_of(this.src[this.pos])
      if c == 32 || c == 9 || c == 10 || c == 13 {
        this.pos = this.pos + 1
      } else {
        return null
      }
    }
  }

  public sig code() -> Int {
    if this.pos >= this.n { return -1 }
    return code_of(this.src[this.pos])
  }

  public sig expect(literal: String) {
    var i = 0
    while i < len(literal) {
      if this.pos >= this.n || this.src[this.pos] != literal[i] {
        this.fail("invalid literal, expected '" + literal + "'")
      }
      this.pos = this.pos + 1
      i = i + 1
    }
  }

  public sig value() {
    this.skip()
    let c = this.code()
    if c == 123 { return this.object() }
    if c == 91 { return this.array() }
    if c == 34 { return this.string() }
    if c == 116 {
      this.expect("true")
      return true
    }
    if c == 102 {
      this.expect("false")
      return false
    }
    if c == 110 {
      this.expect("null")
      return null
    }
    if c == 45 || (c >= 48 && c <= 57) { return this.number() }
    if c == -1 { this.fail("unexpected end of input") }
    this.fail("unexpected character '" + str(this.src[this.pos]) + "'")
  }

  public sig object() {
    # Build object entries through the Map API, then return its native Dict.
    # This avoids a nested indexed-assignment/call evaluation hazard when a
    # value itself is a recursively parsed array or object.
    var result = new map.Map<String, Any>()
    this.pos = this.pos + 1
    this.skip()
    if this.code() == 125 {
      this.pos = this.pos + 1
      return result.to_dict()
    }
    while true {
      this.skip()
      if this.code() != 34 { this.fail("expected string key") }
      let key = this.string()
      this.skip()
      if this.code() != 58 { this.fail("expected ':' after key") }
      this.pos = this.pos + 1
      # Evaluate the recursive parse before indexed assignment. Keeping the
      # call out of the assignment expression avoids an evaluation-order
      # hazard in nested object/array parsing.
      var parsed_value = this.value()
      result[key] = parsed_value
      this.skip()
      let c = this.code()
      this.pos = this.pos + 1
      if c == 125 { return result.to_dict() }
      if c != 44 {
        this.pos = this.pos - 1
        this.fail("expected ',' or '}'")
      }
    }
  }

  public sig array() {
    var result = []
    this.pos = this.pos + 1
    this.skip()
    if this.code() == 93 {
      this.pos = this.pos + 1
      return result
    }
    while true {
      # Parse the item before mutating the result array.
      let parsed_item = this.value()
      result.add(parsed_item)
      this.skip()
      let c = this.code()
      this.pos = this.pos + 1
      if c == 93 { return result }
      if c != 44 {
        this.pos = this.pos - 1
        this.fail("expected ',' or ']'")
      }
    }
  }

  public sig hex4() -> Int {
    var v = 0
    var i = 0
    while i < 4 {
      if this.pos >= this.n { this.fail("bad \\u escape") }
      let c = this.code()
      var d = -1
      if c >= 48 && c <= 57 { d = c - 48 }
      if c >= 97 && c <= 102 { d = c - 87 }
      if c >= 65 && c <= 70 { d = c - 55 }
      if d < 0 { this.fail("bad \\u escape") }
      v = v * 16 + d
      this.pos = this.pos + 1
      i = i + 1
    }
    return v
  }

  public sig string() -> String {
    this.pos = this.pos + 1
    var out = ""
    while true {
      if this.pos >= this.n { this.fail("unterminated string") }
      let ch = this.src[this.pos]
      let c = code_of(ch)
      if c == 34 {
        this.pos = this.pos + 1
        return out
      }
      if c == 92 {
        this.pos = this.pos + 1
        let e = this.code()
        this.pos = this.pos + 1
        if e == 110 { out = out + "\n" }
        else if e == 116 { out = out + "\t" }
        else if e == 114 { out = out + "\r" }
        else if e == 98 { out = out + char(8) }
        else if e == 102 { out = out + char(12) }
        else if e == 34 { out = out + "\"" }
        else if e == 92 { out = out + "\\" }
        else if e == 47 { out = out + "/" }
        else if e == 117 {
          var cp = this.hex4()
          if cp >= 55296 && cp <= 56319 && this.code() == 92 {
            this.pos = this.pos + 2
            let low = this.hex4()
            cp = 65536 + (cp - 55296) * 1024 + (low - 56320)
          }
          out = out + utf8(cp)
        } else {
          this.pos = this.pos - 1
          this.fail("invalid escape")
        }
      } else if c < 32 {
        this.fail("control character in string")
      } else {
        out = out + ch
        this.pos = this.pos + 1
      }
    }
  }

  public sig number() {
    let start = this.pos
    var is_float = false
    if this.code() == 45 { this.pos = this.pos + 1 }
    while this.pos < this.n {
      let c = this.code()
      if c >= 48 && c <= 57 {
        this.pos = this.pos + 1
      } else if c == 46 || c == 101 || c == 69 || c == 43 || c == 45 {
        is_float = true
        this.pos = this.pos + 1
      } else {
        break
      }
    }
    let text = this.src.slice(start, this.pos)
    if text == "-" || text == "" { this.fail("invalid number") }
    if is_float { return float(text) }
    return int(text)
  }
}

# Code point -> UTF-8 String.
public sig utf8(cp: Int) -> String {
  if cp < 128 { return str(char(cp)) }
  if cp < 2048 { return "" + char(192 | (cp >> 6)) + char(128 | (cp & 63)) }
  if cp < 65536 { return "" + char(224 | (cp >> 12)) + char(128 | ((cp >> 6) & 63)) + char(128 | (cp & 63)) }
  return "" + char(240 | (cp >> 18)) + char(128 | ((cp >> 12) & 63)) + char(128 | ((cp >> 6) & 63)) + char(128 | (cp & 63))
}

public sig parse(text: String) {
  var reader = new JsonReader(text)
  var value = reader.value()
  reader.skip()
  if reader.pos < reader.n { reader.fail("unexpected trailing data") }
  return value
}

# parse() that returns `fallback` instead of throwing.
public sig try_parse(text: String, fallback = null) {
  try {
    return parse(text)
  } catch _ {
    return fallback
  }
}

public sig quote(text: String) -> String {
  var out = "\""
  var i = 0
  let n = len(text)
  while i < n {
    let ch = text[i]
    let c = code_of(ch)
    if c == 34 { out = out + "\\\"" }
    else if c == 92 { out = out + "\\\\" }
    else if c == 10 { out = out + "\\n" }
    else if c == 13 { out = out + "\\r" }
    else if c == 9 { out = out + "\\t" }
    else if c < 32 {
      let digits = "0123456789abcdef"
      out = out + "\\u00" + digits[c >> 4] + digits[c & 15]
    } else {
      out = out + ch
    }
    i = i + 1
  }
  return out + "\""
}

sig write(value, indent: Int, level: Int, sort_keys: Bool) -> String {
  if value == null { return "null" }
  let t = type_name(value)
  if t == "bool" {
    if value { return "true" }
    return "false"
  }
  if t == "int" { return str(value) }
  if t == "float" { return str(value) }
  if is_string(value) { return quote(value) }
  let pretty = indent > 0
  var nl = ""
  var pad = ""
  var pad_close = ""
  if pretty {
    nl = "\n"
    pad = " ".repeat(indent * (level + 1))
    pad_close = " ".repeat(indent * level)
  }
  if is_array(value) {
    if len(value) == 0 { return "[]" }
    var parts = []
    for item in value { parts.add(pad + write(item, indent, level + 1, sort_keys)) }
    return "[" + nl + ("," + nl).join(parts) + nl + pad_close + "]"
  }
  if is_dict(value) {
    var keys = value.keys()
    if len(keys) == 0 { return "{}" }
    if sort_keys { keys.sort() }
    var parts = []
    var colon = ":"
    if pretty { colon = ": " }
    for key in keys {
      parts.add(pad + quote(str(key)) + colon + write(value[key], indent, level + 1, sort_keys))
    }
    return "{" + nl + ("," + nl).join(parts) + nl + pad_close + "}"
  }
  return quote(str(value))
}

public sig stringify(value, indent: Int = 0, sort_keys: Bool = false) -> String {
  return write(value, indent, 0, sort_keys)
}

public sig pretty(value, sort_keys: Bool = false) -> String {
  return write(value, 2, 0, sort_keys)
}

public sig load(path: String) {
  return parse(file.open(path).readText())
}

public sig save(path: String, value, indent: Int = 2) -> Bool {
  file.open(path).writeText(stringify(value, indent) + "\n")
  return true
}
