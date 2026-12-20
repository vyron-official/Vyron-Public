# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package regex

# regex - backtracking regular expressions in pure Vyron.
#
#   import regex
#   let re = regex.compile("(\\d+)-(\\d+)")
#   let m = re.search("call 555-1234 now")
#   println(m.text, m.group(1), m.group(2), m.start, m.end)   # 555-1234 555 1234 5 13
#   println(re.test("no digits"))                              # false
#   println(regex.compile("[a-z]+").find_all("ab 12 cd"))      # [ab, cd]
#   println(regex.compile("(\\w+)@(\\w+)").replace_all("a@b c@d", "$2:$1"))   # b:a d:c
#   println(regex.compile("\\s*,\\s*").split("a , b,c"))       # [a, b, c]
#   println(regex.compile("hello", true).test("HeLLo"))        # case-insensitive
#   println(regex.search("x(y+)z", "xyyz").group(1))           # yy  (one-shot helpers)
#
# Syntax: literals . [abc] [^a-z] \d \D \w \W \s \S \b \B ^ $ | ( ) (?: )
# quantifiers * + ? {n} {n,} {n,m} (add ? for lazy), escapes \n \t \r \\ \. etc.
# Replacement text: $1 or \1 for groups, $0 for the whole match, $$ for "$".
# Matching is by character; recursion depth grows with nested alternation/groups,
# not with the length of simple repeats (a*, \d+, [a-z]*, .* are looped).

import exception

sig bad(message: String) {
  throw new exception.RuntimeException("regex: " + message)
}

sig unit_of(c) {
  if type_name(c) == "char" { return int(c) }
  return str(c)
}

sig units_of(text: String) {
  var out = []
  var i = 0
  let n = len(text)
  while i < n {
    out.add(unit_of(text[i]))
    i = i + 1
  }
  return out
}

sig join_units(units, a: Int, b: Int) -> String {
  var out = ""
  var i = a
  while i < b {
    let u = units[i]
    if is_string(u) { out = out + u } else { out = out + char(u) }
    i = i + 1
  }
  return out
}

sig lower_unit(u) {
  if !is_string(u) && u >= 65 && u <= 90 { return u + 32 }
  return u
}

sig upper_unit(u) {
  if !is_string(u) && u >= 97 && u <= 122 { return u - 32 }
  return u
}

sig is_word(u) -> Bool {
  if is_string(u) { return false }
  return (u >= 48 && u <= 57) || (u >= 65 && u <= 90) || (u >= 97 && u <= 122) || u == 95
}

# --- opcodes ---------------------------------------------------------------
const CHAR: Int = 1
const ANY: Int = 2
const CLASS: Int = 3
const SPLIT: Int = 4
const JMP: Int = 5
const SAVE: Int = 6
const REPEAT: Int = 7
const BOL: Int = 8
const EOL: Int = 9
const WORDB: Int = 10
const NWORDB: Int = 11
const MATCH: Int = 12

# --- parser (pattern -> AST) --------------------------------------------------
class Parser {
  public var src: String = ""
  public var n: Int = 0
  public var pos: Int = 0
  public var groups: Int = 0
  public var icase: Bool = false

  init(pattern: String, icase: Bool) {
    this.src = pattern
    this.n = len(pattern)
    this.icase = icase
  }

  public sig more() -> Bool { return this.pos < this.n }

  public sig peek() {
    if this.pos >= this.n { return -1 }
    return unit_of(this.src[this.pos])
  }

  public sig next_unit() {
    let u = this.peek()
    this.pos = this.pos + 1
    return u
  }

  public sig lit(u) {
    if this.icase { return lower_unit(u) }
    return u
  }

  public sig parse_alt() {
    var branches = [this.parse_cat()]
    while this.peek() == 124 {
      this.pos = this.pos + 1
      branches.add(this.parse_cat())
    }
    if len(branches) == 1 { return branches[0] }
    return ["alt", branches]
  }

  public sig parse_cat() {
    var items = []
    while this.more() {
      let p = this.peek()
      if p == 124 || p == 41 { break }
      items.add(this.parse_repeat())
    }
    return ["cat", items]
  }

  public sig parse_repeat() {
    var atom = this.parse_atom()
    while this.more() {
      let p = this.peek()
      var lo = 0
      var hi = -1
      if p == 42 {
        this.pos = this.pos + 1
      } else if p == 43 {
        lo = 1
        this.pos = this.pos + 1
      } else if p == 63 {
        hi = 1
        this.pos = this.pos + 1
      } else if p == 123 && this.brace_ahead() {
        this.pos = this.pos + 1
        lo = this.number()
        hi = lo
        if this.peek() == 44 {
          this.pos = this.pos + 1
          hi = -1
          if this.peek() != 125 { hi = this.number() }
        }
        if this.peek() != 125 { bad("unterminated {} quantifier") }
        this.pos = this.pos + 1
      } else {
        break
      }
      var lazy = false
      if this.peek() == 63 {
        lazy = true
        this.pos = this.pos + 1
      }
      atom = ["rep", atom, lo, hi, lazy]
    }
    return atom
  }

  public sig brace_ahead() -> Bool {
    var i = this.pos + 1
    var saw = false
    while i < this.n {
      let c = unit_of(this.src[i])
      if is_string(c) { return false }
      if c >= 48 && c <= 57 {
        saw = true
      } else if c == 44 {
        # comma ok
      } else if c == 125 {
        return saw
      } else {
        return false
      }
      i = i + 1
    }
    return false
  }

  public sig number() -> Int {
    var v = 0
    var digits = 0
    while this.peek() != -1 && !is_string(this.peek()) && this.peek() >= 48 && this.peek() <= 57 {
      v = v * 10 + (this.peek() - 48)
      this.pos = this.pos + 1
      digits = digits + 1
    }
    if digits == 0 { bad("expected a number in {} quantifier") }
    return v
  }

  public sig parse_atom() {
    let c = this.next_unit()
    if c == 40 {
      var index = -1
      if this.peek() == 63 {
        this.pos = this.pos + 1
        if this.next_unit() != 58 { bad("only (?:...) groups are supported") }
      } else {
        this.groups = this.groups + 1
        index = this.groups
      }
      let inner = this.parse_alt()
      if this.next_unit() != 41 { bad("missing ')'") }
      return ["grp", inner, index]
    }
    if c == 46 { return ["any"] }
    if c == 94 { return ["bol"] }
    if c == 36 { return ["eol"] }
    if c == 91 { return this.parse_class() }
    if c == 92 { return this.parse_escape(false) }
    if c == 42 || c == 43 || c == 63 { bad("nothing to repeat at position " + str(this.pos - 1)) }
    return ["chr", this.lit(c)]
  }

  # Ranges for \d \w \s.
  public sig shorthand(letter: Int) {
    if letter == 100 { return [[48, 57]] }
    if letter == 119 { return [[48, 57], [65, 90], [97, 122], [95, 95]] }
    return [[32, 32], [9, 13]]
  }

  public sig parse_escape(in_class: Bool) {
    let e = this.next_unit()
    if e == -1 { bad("pattern ends with a backslash") }
    if e == 100 || e == 119 || e == 115 { return ["cls", false, this.shorthand(e)] }
    if e == 68 || e == 87 || e == 83 { return ["cls", true, this.shorthand(e + 32)] }
    if !in_class {
      if e == 98 { return ["wordb"] }
      if e == 66 { return ["nwordb"] }
    }
    if e == 110 { return ["chr", 10] }
    if e == 116 { return ["chr", 9] }
    if e == 114 { return ["chr", 13] }
    return ["chr", this.lit(e)]
  }

  public sig parse_class() {
    var negated = false
    if this.peek() == 94 {
      negated = true
      this.pos = this.pos + 1
    }
    var ranges = []
    var first = true
    while true {
      if !this.more() { bad("missing ']'") }
      let c = this.next_unit()
      if c == 93 && !first { break }
      first = false
      var lo = c
      if c == 92 {
        let node = this.parse_escape(true)
        if node[0] == "cls" {
          if node[1] {
            bad("negated shorthand inside [] is not supported")
          }
          for r in node[2] { ranges.add(r) }
          continue
        }
        lo = node[1]
      }
      if this.peek() == 45 && this.pos + 1 < this.n && unit_of(this.src[this.pos + 1]) != 93 {
        this.pos = this.pos + 1
        var hi = this.next_unit()
        if hi == 92 { hi = this.parse_escape(true)[1] }
        if is_string(lo) || is_string(hi) { bad("ranges over non-ASCII characters are not supported") }
        if hi < lo { bad("bad range in []") }
        ranges.add([lo, hi])
      } else {
        if is_string(lo) {
          ranges.add([lo, lo])
        } else {
          ranges.add([lo, lo])
        }
      }
    }
    return ["cls", negated, ranges]
  }
}

# --- compiler (AST -> program) -------------------------------------------------
class Prog {
  public var op = []
  public var a = []
  public var b = []
  public var c = []
  public var d = []

  public sig emit(op: Int, a, b, c, d) -> Int {
    this.op.add(op)
    this.a.add(a)
    this.b.add(b)
    this.c.add(c)
    this.d.add(d)
    return len(this.op) - 1
  }
}

sig is_single(node) -> Bool {
  let t = node[0]
  return t == "chr" || t == "any" || t == "cls"
}

sig emit_node(p: Prog, node) {
  let t = node[0]
  if t == "chr" {
    p.emit(CHAR, node[1], 0, 0, false)
  } else if t == "any" {
    p.emit(ANY, 0, 0, 0, false)
  } else if t == "cls" {
    p.emit(CLASS, node[1], node[2], 0, false)
  } else if t == "cat" {
    for item in node[1] { emit_node(p, item) }
  } else if t == "alt" {
    var jumps = []
    let branches = node[1]
    var i = 0
    while i < len(branches) {
      if i < len(branches) - 1 {
        let split = p.emit(SPLIT, 0, 0, 0, false)
        p.a[split] = split + 1
        emit_node(p, branches[i])
        jumps.add(p.emit(JMP, 0, 0, 0, false))
        p.b[split] = len(p.op)
      } else {
        emit_node(p, branches[i])
      }
      i = i + 1
    }
    for j in jumps { p.a[j] = len(p.op) }
  } else if t == "grp" {
    if node[2] >= 0 { p.emit(SAVE, node[2] * 2, 0, 0, false) }
    emit_node(p, node[1])
    if node[2] >= 0 { p.emit(SAVE, node[2] * 2 + 1, 0, 0, false) }
  } else if t == "bol" {
    p.emit(BOL, 0, 0, 0, false)
  } else if t == "eol" {
    p.emit(EOL, 0, 0, 0, false)
  } else if t == "wordb" {
    p.emit(WORDB, 0, 0, 0, false)
  } else if t == "nwordb" {
    p.emit(NWORDB, 0, 0, 0, false)
  } else if t == "rep" {
    let inner = node[1]
    let lo = node[2]
    let hi = node[3]
    let lazy = node[4]
    if is_single(inner) {
      var single = new Prog()
      emit_node(single, inner)
      p.emit(REPEAT, [single.op[0], single.a[0], single.b[0]], lo, hi, lazy)
    } else {
      var k = 0
      while k < lo {
        emit_node(p, inner)
        k = k + 1
      }
      if hi == -1 {
        let split = p.emit(SPLIT, 0, 0, 0, false)
        emit_node(p, inner)
        p.emit(JMP, split, 0, 0, false)
        let exit = len(p.op)
        if lazy {
          p.a[split] = exit
          p.b[split] = split + 1
        } else {
          p.a[split] = split + 1
          p.b[split] = exit
        }
      } else {
        var splits = []
        var m = lo
        while m < hi {
          splits.add(p.emit(SPLIT, 0, 0, 0, false))
          emit_node(p, inner)
          m = m + 1
        }
        let exit = len(p.op)
        for s in splits {
          if lazy {
            p.a[s] = exit
            p.b[s] = s + 1
          } else {
            p.a[s] = s + 1
            p.b[s] = exit
          }
        }
      }
    }
  }
}

# --- matcher -------------------------------------------------------------------
sig in_class(neg: Bool, ranges, u, icase: Bool) -> Bool {
  var hit = false
  if !is_string(u) {
    for r in ranges {
      if u >= r[0] && u <= r[1] {
        hit = true
        break
      }
    }
    if !hit && icase {
      let l = lower_unit(u)
      let h = upper_unit(u)
      for r in ranges {
        if (l >= r[0] && l <= r[1]) || (h >= r[0] && h <= r[1]) {
          hit = true
          break
        }
      }
    }
  }
  return hit != neg
}

sig atom_matches(kind: Int, arg, extra, u, icase: Bool) -> Bool {
  if kind == CHAR { return u == arg }
  if kind == ANY { return u != 10 }
  return in_class(arg, extra, u, icase)
}

# Returns the end index of a match starting at pc/i, or -1. caps is updated.
sig run(prog: Prog, text, pc0: Int, i0: Int, caps, icase: Bool) -> Int {
  var pc = pc0
  var i = i0
  let n = len(text)
  while true {
    let op = prog.op[pc]
    if op == MATCH { return i }
    if op == CHAR {
      if i >= n { return -1 }
      var u = text[i]
      if icase { u = lower_unit(u) }
      if u != prog.a[pc] { return -1 }
      i = i + 1
      pc = pc + 1
    } else if op == ANY {
      if i >= n || text[i] == 10 { return -1 }
      i = i + 1
      pc = pc + 1
    } else if op == CLASS {
      if i >= n { return -1 }
      if !in_class(prog.a[pc], prog.b[pc], text[i], icase) { return -1 }
      i = i + 1
      pc = pc + 1
    } else if op == JMP {
      pc = prog.a[pc]
    } else if op == SPLIT {
      let first = run(prog, text, prog.a[pc], i, caps, icase)
      if first >= 0 { return first }
      pc = prog.b[pc]
    } else if op == SAVE {
      let slot = prog.a[pc]
      let old = caps[slot]
      caps[slot] = i
      let r = run(prog, text, pc + 1, i, caps, icase)
      if r >= 0 { return r }
      caps[slot] = old
      return -1
    } else if op == BOL {
      if i != 0 { return -1 }
      pc = pc + 1
    } else if op == EOL {
      if i != n { return -1 }
      pc = pc + 1
    } else if op == WORDB || op == NWORDB {
      var before = false
      var after = false
      if i > 0 { before = is_word(text[i - 1]) }
      if i < n { after = is_word(text[i]) }
      let at_boundary = before != after
      if op == WORDB && !at_boundary { return -1 }
      if op == NWORDB && at_boundary { return -1 }
      pc = pc + 1
    } else if op == REPEAT {
      let atom = prog.a[pc]
      let lo = prog.b[pc]
      let hi = prog.c[pc]
      let lazy = prog.d[pc]
      let kind = atom[0]
      let arg = atom[1]
      let extra = atom[2]
      var count = 0
      if lazy {
        while count < lo {
          if i + count >= n || !atom_matches(kind, arg, extra, icase ? lower_unit(text[i + count]) : text[i + count], icase) { return -1 }
          count = count + 1
        }
        while true {
          let r = run(prog, text, pc + 1, i + count, caps, icase)
          if r >= 0 { return r }
          if (hi != -1 && count >= hi) || i + count >= n { return -1 }
          if !atom_matches(kind, arg, extra, icase ? lower_unit(text[i + count]) : text[i + count], icase) { return -1 }
          count = count + 1
        }
      }
      while (hi == -1 || count < hi) && i + count < n {
        var u = text[i + count]
        if icase && kind == CHAR { u = lower_unit(u) }
        if !atom_matches(kind, arg, extra, u, icase) { break }
        count = count + 1
      }
      if count < lo { return -1 }
      while count >= lo {
        let r = run(prog, text, pc + 1, i + count, caps, icase)
        if r >= 0 { return r }
        count = count - 1
      }
      return -1
    } else {
      bad("internal error: bad opcode")
    }
  }
}

public class Match {
  public var start: Int = 0
  public var end: Int = 0
  public var text: String = ""
  public var groups = []

  init(start: Int, end: Int, text: String, groups) {
    this.start = start
    this.end = end
    this.text = text
    this.groups = groups
  }

  # group(0) is the whole match; unmatched groups are null.
  public sig group(index: Int = 0) {
    if index == 0 { return this.text }
    if index < 1 || index > len(this.groups) { bad("no such group " + str(index)) }
    return this.groups[index - 1]
  }
}

public class Regex {
  public var pattern: String = ""
  public var ignore_case: Bool = false
  public var group_count: Int = 0
  private var prog: Prog

  init(pattern: String, ignore_case: Bool = false) {
    var parser = new Parser(pattern, ignore_case)
    let ast = parser.parse_alt()
    if parser.more() { bad("unmatched ')' at position " + str(parser.pos)) }
    var p = new Prog()
    emit_node(p, ast)
    p.emit(MATCH, 0, 0, 0, false)
    this.pattern = pattern
    this.ignore_case = ignore_case
    this.group_count = parser.groups
    this.prog = p
  }

  sig make_match(text, units, start: Int, end: Int, caps) -> Match {
    var groups = []
    var g = 1
    while g <= this.group_count {
      let a = caps[g * 2]
      let b = caps[g * 2 + 1]
      if a >= 0 && b >= 0 { groups.add(join_units(units, a, b)) } else { groups.add(null) }
      g = g + 1
    }
    return new Match(start, end, join_units(units, start, end), groups)
  }

  sig try_at(units, start: Int) {
    var caps = []
    var k = 0
    while k < (this.group_count + 1) * 2 {
      caps.add(-1)
      k = k + 1
    }
    var haystack = units
    let end = run(this.prog, haystack, 0, start, caps, this.ignore_case)
    if end < 0 { return null }
    return [end, caps]
  }

  sig prepare(text: String) {
    var units = units_of(text)
    if this.ignore_case {
      var lowered = []
      for u in units { lowered.add(lower_unit(u)) }
      return [units, lowered]
    }
    return [units, units]
  }

  # Leftmost match at or after `start`, or null.
  public sig search(text: String, start: Int = 0) {
    let both = this.prepare(text)
    return this.search_units(both[0], both[1], start)
  }

  sig search_units(shown, scan, start: Int) {
    var i = start
    let n = len(scan)
    while i <= n {
      let hit = this.try_at(scan, i)
      if hit != null { return this.make_match(shown, shown, i, hit[0], hit[1]) }
      i = i + 1
    }
    return null
  }

  public sig test(text: String) -> Bool {
    return this.search(text) != null
  }

  # Match anchored at the beginning of `text` (not necessarily the whole text).
  public sig match_start(text: String) {
    let both = this.prepare(text)
    let hit = this.try_at(both[1], 0)
    if hit == null { return null }
    return this.make_match(both[0], both[0], 0, hit[0], hit[1])
  }

  # True only if the whole text matches.
  public sig full_match(text: String) -> Bool {
    let both = this.prepare(text)
    var i = 0
    let hit = this.try_at(both[1], 0)
    if hit == null { return false }
    if hit[0] == len(both[1]) { return true }
    # a shorter greedy match may hide a full one: retry anchored with $
    var anchored = new Regex("(?:" + this.pattern + ")$", this.ignore_case)
    return anchored.match_start(text) != null
  }

  public sig find_matches(text: String) {
    let both = this.prepare(text)
    var out = []
    var i = 0
    let n = len(both[1])
    while i <= n {
      let m = this.search_units(both[0], both[1], i)
      if m == null { break }
      out.add(m)
      if m.end == m.start { i = m.end + 1 } else { i = m.end }
    }
    return out
  }

  # Whole-match strings of every non-overlapping match.
  public sig find_all(text: String) {
    var out = []
    for m in this.find_matches(text) { out.add(m.text) }
    return out
  }

  sig expand(replacement: String, m: Match) -> String {
    var out = ""
    var i = 0
    let n = len(replacement)
    while i < n {
      let c = replacement[i]
      var code = -1
      if type_name(c) == "char" { code = int(c) }
      if (code == 36 || code == 92) && i + 1 < n {
        let d = replacement[i + 1]
        if type_name(d) == "char" {
          let dc = int(d)
          if dc >= 48 && dc <= 57 {
            let index = dc - 48
            if index == 0 {
              out = out + m.text
            } else if index <= len(m.groups) {
              let g = m.groups[index - 1]
              if g != null { out = out + g }
            }
            i = i + 2
            continue
          }
          if code == 36 && dc == 36 {
            out = out + "$"
            i = i + 2
            continue
          }
        }
      }
      out = out + c
      i = i + 1
    }
    return out
  }

  # Replace every match (or the first `count` when count > 0).
  public sig replace_all(text: String, replacement: String, count: Int = 0) -> String {
    let both = this.prepare(text)
    let matches = this.find_matches(text)
    var out = ""
    var last = 0
    var done = 0
    for m in matches {
      if count > 0 && done >= count { break }
      out = out + join_units(both[0], last, m.start) + this.expand(replacement, m)
      last = m.end
      done = done + 1
    }
    return out + join_units(both[0], last, len(both[0]))
  }

  public sig split(text: String) {
    let both = this.prepare(text)
    var parts = []
    var last = 0
    for m in this.find_matches(text) {
      if m.end == m.start { continue }
      parts.add(join_units(both[0], last, m.start))
      last = m.end
    }
    parts.add(join_units(both[0], last, len(both[0])))
    return parts
  }
}

public sig compile(pattern: String, ignore_case: Bool = false) -> Regex {
  return new Regex(pattern, ignore_case)
}

# One-shot helpers (compile each call; keep a compiled Regex in loops).
public sig test(pattern: String, text: String) -> Bool { return new Regex(pattern).test(text) }
public sig search(pattern: String, text: String) { return new Regex(pattern).search(text) }
public sig find_all(pattern: String, text: String) { return new Regex(pattern).find_all(text) }
public sig replace_all(pattern: String, text: String, replacement: String) -> String {
  return new Regex(pattern).replace_all(text, replacement)
}
public sig split(pattern: String, text: String) { return new Regex(pattern).split(text) }

# Escape regex metacharacters so `text` matches literally.
public sig escape(text: String) -> String {
  let special = "\\.^$|?*+()[]{}"
  var out = ""
  var i = 0
  while i < len(text) {
    let c = text[i]
    if type_name(c) == "char" && special.contains(str(c)) { out = out + "\\" }
    out = out + c
    i = i + 1
  }
  return out
}
