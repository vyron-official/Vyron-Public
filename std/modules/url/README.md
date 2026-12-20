# url

URL parse/build/encode/decode/join.

```
import url
```

url - parse, build, encode and join URLs.

  import url
  let u = url.parse("https://u:p@example.com:8080/a/b?x=1&y=two%20words#top")
  println(u["host"], u["port"], u["path"], u["query"]["y"], u["fragment"])
  println(url.build({"scheme": "https", "host": "e.com", "path": "/p", "query": {"q": "a b"}}))
  println(url.encode("a b&c"), url.decode("a%20b"))
  println(url.join("https://e.com/a/b", "../c"))

## Public API

- `public sig encode(text: String) -> String`
- `public sig decode(text: String, plus_is_space: Bool = false) -> String`
- `public sig parse_query(query: String)`
- `public sig build_query(params) -> String`
- `public sig parse(text: String)`
- `public sig build(parts) -> String`
- `public sig join(base: String, ref: String) -> String`
