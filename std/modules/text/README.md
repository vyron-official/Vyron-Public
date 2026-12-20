# text

String helpers: padding, wrapping, case conversion, levenshtein, glob.

```
import text
```

text - everyday string helpers missing from the core.

  import text
  println(text.pad_left("7", 3, "0"))              # 007
  println(text.center("hi", 8, "*"))               # ***hi***
  println(text.wrap("a long sentence here", 10))   # array of lines
  println(text.snake_case("HelloWorldFoo"))        # hello_world_foo
  println(text.camel_case("hello_world_foo"))      # helloWorldFoo
  println(text.title("hello big world"))           # Hello Big World
  println(text.levenshtein("kitten", "sitting"))   # 3
  println(text.glob("*.vy", "main.vy"))            # true
  println(text.truncate("abcdefghij", 6))          # abc...
  println(text.count("banana", "an"))              # 2

## Public API

- `public sig pad_left(s: String, width: Int, fill: String = " ") -> String`
- `public sig pad_right(s: String, width: Int, fill: String = " ") -> String`
- `public sig center(s: String, width: Int, fill: String = " ") -> String`
- `public sig truncate(s: String, max_len: Int, ellipsis: String = "...") -> String`
- `public sig is_blank(s: String) -> Bool { return s.trim() == "" }`
- `public sig count(s: String, part: String) -> Int`
- `public sig wrap(s: String, width: Int)`
- `public sig title(s: String) -> String`
- `public sig snake_case(s: String) -> String`
- `public sig kebab_case(s: String) -> String`
- `public sig camel_case(s: String) -> String`
- `public sig pascal_case(s: String) -> String`
- `public sig levenshtein(a: String, b: String) -> Int`
- `public sig glob(pattern: String, s: String) -> Bool`
