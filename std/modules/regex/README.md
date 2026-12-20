# regex

Backtracking regular expressions in pure Vyron: search, find_all, replace, split, groups.

```
import regex
```

regex - backtracking regular expressions in pure Vyron.

  import regex
  let re = regex.compile("(\\d+)-(\\d+)")
  let m = re.search("call 555-1234 now")
  println(m.text, m.group(1), m.group(2), m.start, m.end)   # 555-1234 555 1234 5 13
  println(re.test("no digits"))                              # false
  println(regex.compile("[a-z]+").find_all("ab 12 cd"))      # [ab, cd]
  println(regex.compile("(\\w+)@(\\w+)").replace_all("a@b c@d", "$2:$1"))   # b:a d:c
  println(regex.compile("\\s*,\\s*").split("a , b,c"))       # [a, b, c]
  println(regex.compile("hello", true).test("HeLLo"))        # case-insensitive
  println(regex.search("x(y+)z", "xyyz").group(1))           # yy  (one-shot helpers)

Syntax: literals . [abc] [^a-z] \d \D \w \W \s \S \b \B ^ $ | ( ) (?: )
quantifiers * + ? {n} {n,} {n,m} (add ? for lazy), escapes \n \t \r \\ \. etc.
Replacement text: $1 or \1 for groups, $0 for the whole match, $$ for "$".
Matching is by character; recursion depth grows with nested alternation/groups,
not with the length of simple repeats (a*, \d+, [a-z]*, .* are looped).

## Public API

- `public class Match`
- `public class Regex`
- `public sig compile(pattern: String, ignore_case: Bool = false) -> Regex`
- `public sig test(pattern: String, text: String) -> Bool { return new Regex(pattern).test(text) }`
- `public sig search(pattern: String, text: String) { return new Regex(pattern).search(text) }`
- `public sig find_all(pattern: String, text: String) { return new Regex(pattern).find_all(text) }`
- `public sig replace_all(pattern: String, text: String, replacement: String) -> String`
- `public sig split(pattern: String, text: String) { return new Regex(pattern).split(text) }`
- `public sig escape(text: String) -> String`
