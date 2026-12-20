# json

JSON parser and writer (pure Vyron).

```
import json
```

json - JSON parser and writer in pure Vyron.

  import json
  let data = json.parse("{\"name\": \"vy\", \"tags\": [1, 2.5, true, null]}")
  println(data["name"])
  println(json.stringify(data))              # compact
  println(json.pretty(data))                 # 2-space indent
  let value = json.load("config.json")       # parse a file
  json.save("out.json", data, 2)             # write a file

Mapping: object <-> Dict, array <-> Array, number <-> Int/Float,
true/false <-> Bool, null <-> null, string <-> String.
Errors throw RuntimeException("json: ... at line L, column C").

## Public API

- `public sig utf8(cp: Int) -> String`
- `public sig parse(text: String)`
- `public sig try_parse(text: String, fallback = null)`
- `public sig quote(text: String) -> String`
- `public sig stringify(value, indent: Int = 0, sort_keys: Bool = false) -> String`
- `public sig pretty(value, sort_keys: Bool = false) -> String`
- `public sig load(path: String)`
- `public sig save(path: String, value, indent: Int = 2) -> Bool`
