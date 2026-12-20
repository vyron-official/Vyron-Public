# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package text

# text - everyday string helpers missing from the core.
#
#   import text
#   println(text.pad_left("7", 3, "0"))              # 007
#   println(text.center("hi", 8, "*"))               # ***hi***
#   println(text.wrap("a long sentence here", 10))   # array of lines
#   println(text.snake_case("HelloWorldFoo"))        # hello_world_foo
#   println(text.camel_case("hello_world_foo"))      # helloWorldFoo
#   println(text.title("hello big world"))           # Hello Big World
#   println(text.levenshtein("kitten", "sitting"))   # 3
#   println(text.glob("*.vy", "main.vy"))            # true
#   println(text.truncate("abcdefghij", 6))          # abc...
#   println(text.count("banana", "an"))              # 2

public sig pad_left(s: String, width: Int, fill: String = " ") -> String {
  var out = s
  while len(out) < width { out = fill + out }
  return out
}

public sig pad_right(s: String, width: Int, fill: String = " ") -> String {
  var out = s
  while len(out) < width { out = out + fill }
  return out
}

public sig center(s: String, width: Int, fill: String = " ") -> String {
  let total = width - len(s)
  if total <= 0 { return s }
  let left = total / 2
  return fill.repeat(left) + s + fill.repeat(total - left)
}

public sig truncate(s: String, max_len: Int, ellipsis: String = "...") -> String {
  if len(s) <= max_len { return s }
  if max_len <= len(ellipsis) { return s.slice(0, max_len) }
  return s.slice(0, max_len - len(ellipsis)) + ellipsis
}

public sig is_blank(s: String) -> Bool { return s.trim() == "" }

public sig count(s: String, part: String) -> Int {
  if part == "" { return 0 }
  var n = 0
  var i = 0
  while i + len(part) <= len(s) {
    if s.slice(i, i + len(part)) == part {
      n = n + 1
      i = i + len(part)
    } else {
      i = i + 1
    }
  }
  return n
}

public sig wrap(s: String, width: Int) {
  var lines = []
  var line = ""
  for word in s.split(" ") {
    if word == "" { continue }
    if line == "" {
      line = word
    } else if len(line) + 1 + len(word) <= width {
      line = line + " " + word
    } else {
      lines.add(line)
      line = word
    }
  }
  if line != "" { lines.add(line) }
  return lines
}

public sig title(s: String) -> String {
  var out = []
  for word in s.split(" ") {
    if word == "" {
      out.add(word)
    } else {
      out.add(word.slice(0, 1).upper() + word.slice(1, len(word)).lower())
    }
  }
  return " ".join(out)
}

sig words_of(s: String) {
  var words = []
  var cur = ""
  var i = 0
  while i < len(s) {
    let ch = s[i]
    var code = 256
    if type_name(ch) == "char" { code = int(ch) }
    let upper = code >= 65 && code <= 90
    let alnum = upper || (code >= 97 && code <= 122) || (code >= 48 && code <= 57) || code > 127
    if !alnum {
      if cur != "" {
        words.add(cur)
        cur = ""
      }
    } else if upper && cur != "" && !(i > 0 && type_name(s[i - 1]) == "char" && int(s[i - 1]) >= 65 && int(s[i - 1]) <= 90) {
      words.add(cur)
      cur = "" + ch
    } else {
      cur = cur + ch
    }
    i = i + 1
  }
  if cur != "" { words.add(cur) }
  return words
}

public sig snake_case(s: String) -> String {
  var out = []
  for w in words_of(s) { out.add(w.lower()) }
  return "_".join(out)
}

public sig kebab_case(s: String) -> String {
  return snake_case(s).replace("_", "-")
}

public sig camel_case(s: String) -> String {
  var out = ""
  var first = true
  for w in words_of(s) {
    if first {
      out = w.lower()
      first = false
    } else {
      out = out + w.slice(0, 1).upper() + w.slice(1, len(w)).lower()
    }
  }
  return out
}

public sig pascal_case(s: String) -> String {
  var out = ""
  for w in words_of(s) { out = out + w.slice(0, 1).upper() + w.slice(1, len(w)).lower() }
  return out
}

public sig levenshtein(a: String, b: String) -> Int {
  let n = len(a)
  let m = len(b)
  var prev = []
  var j = 0
  while j <= m {
    prev.add(j)
    j = j + 1
  }
  var i = 1
  while i <= n {
    var cur = [i]
    j = 1
    while j <= m {
      var cost = 1
      if a[i - 1] == b[j - 1] { cost = 0 }
      var best = prev[j - 1] + cost
      if prev[j] + 1 < best { best = prev[j] + 1 }
      if cur[j - 1] + 1 < best { best = cur[j - 1] + 1 }
      cur.add(best)
      j = j + 1
    }
    prev = cur
    i = i + 1
  }
  return prev[m]
}

sig glob_at(p: String, pi: Int, s: String, si: Int) -> Bool {
  if pi == len(p) { return si == len(s) }
  let pc = str(p[pi])
  if pc == "*" {
    var k = si
    while k <= len(s) {
      if glob_at(p, pi + 1, s, k) { return true }
      k = k + 1
    }
    return false
  }
  if si >= len(s) { return false }
  if pc == "?" || pc == str(s[si]) { return glob_at(p, pi + 1, s, si + 1) }
  return false
}

# Shell-style wildcard match: * any run, ? any one character.
public sig glob(pattern: String, s: String) -> Bool {
  return glob_at(pattern, 0, s, 0)
}
