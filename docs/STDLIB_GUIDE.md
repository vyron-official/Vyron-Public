# Using the Vyron Standard Library — Complete Guide with Examples

Covers every module added in the ecosystem edition (0.9.0). All snippets use only
APIs that were run and checked. Replace library file names only if your platform differs.

## 0. Rules that apply everywhere

```vyron
import json                  # import a module, call json.parse(...)
var db = ...                 # objects that change state: use var
let x = 5                    # let objects are deeply immutable (mutations silently ignored)
```

1. **`var` for stateful objects** (`sqlite.Database`, `png.Image`, `xml2.Element`, `random.Random`, `unittest.Suite`).
2. **Errors** are `RuntimeException`; read `e.message`:
   ```vyron
   try { json.parse("[1,") } catch e { println(e.message) }
   ```
3. **Bytes are `Int[]`** (0..255). **Text is UTF-8 `String`.** Convert with `ffi.to_bytes(text)` / `ffi.from_bytes(bytes)`.
4. **Lambdas** use `=>`: `(x) => x * 2`. **Char + char** is invalid: write `"" + a + b`.
5. **Native libraries** are found automatically (`std/native/<arch>`, then system). Override with `VYRON_FFI_PATH=/dir` or `VYRON_STDLIB_ROOT=/path/to/std`.

---

## 1. json

```vyron
import json

let data = json.parse("{\"name\": \"vy\", \"tags\": [1, 2.5, true, null]}")
println(data["name"], data["tags"][1])        # vy 2.5

var cfg = {"port": 8080, "debug": false, "hosts": ["a", "b"]}
println(json.stringify(cfg))                  # compact
println(json.pretty(cfg))                     # 2-space indent
println(json.stringify(cfg, 4, true))         # indent 4, sorted keys

json.save("cfg.json", cfg)                    # write file (indent 2)
let back = json.load("cfg.json")
println(back == cfg)                          # true

println(json.try_parse("not json", {}))       # {}  (fallback instead of throwing)
try { json.parse("{\"a\": }") } catch e { println(e.message) }
# json: unexpected character '}' at line 1, column 7
```
Unicode escapes and surrogate pairs (`\ud83d\ude00`) are decoded to UTF-8.

## 2. sqlite

```vyron
import sqlite

var db = sqlite.open("app.db")                 # or ":memory:"
db.exec("create table if not exists users(id integer primary key, name text, score real)")

db.exec("insert into users(name, score) values (?, ?)", ["ann", 9.5])
db.exec("insert into users(name, score) values (?, ?)", ["bo", 3])
println(db.last_insert_id())                    # 2

for row in db.query("select * from users where score > ? order by id", [1]) {
  println(row["id"], row["name"], row["score"])
}
println(db.scalar("select count(*) from users"))        # 2
println(db.query_one("select name from users where id=?", [2]))  # {name: bo}
println(db.tables(), db.table_exists("users"))          # [users] true

# transactions
db.begin()
db.exec("delete from users")
db.rollback()                                           # nothing lost

db.script("create table t(a); insert into t values (1); insert into t values (2);")

# parameters accept Int, Float, Bool, String, null
db.exec("insert into users(name, score) values (?, ?)", ["nul", null])

# errors carry SQLite's message
try { db.exec("select * from nope") } catch e { println(e.message) }
# sqlite: prepare failed: no such table: nope

db.close()

# open -> work -> always close
let total = sqlite.with_database(":memory:", (d) => d.scalar("select 41 + 1"))
println(total)                                          # 42
println(sqlite.version())
```

## 3. zlib (compression, gzip, checksums)

```vyron
import zlib
import ffi

let packed = zlib.compress("hello hello hello hello")     # Int[]
println(len(packed), zlib.decompress(packed))

println(zlib.crc32("hello"))                              # 907060870
println(zlib.adler32("hello"))                            # 103547413
println(zlib.crc32_bytes([104, 101, 108, 108, 111]))

# bytes in, bytes out (binary safe)
let gz = zlib.gzip(ffi.to_bytes("abcabcabc"))             # real gzip stream (starts 31, 139)
println(ffi.from_bytes(zlib.gunzip(gz)))
let raw = zlib.deflate_raw(ffi.to_bytes("rawdata"))
println(ffi.from_bytes(zlib.inflate_raw(raw)))

zlib.compress("x", zlib.BEST_COMPRESSION)                 # level 1..9, default -1

# .gz files readable with gunzip / zcat
zlib.gzip_write("notes.txt.gz", "line 1\nline 2\n")
println(zlib.gzip_read("notes.txt.gz"))

println(zlib.ratio("aaaaaaaaaaaaaaaaaaaa"))               # compressed/original
try { zlib.decompress([1, 2, 3, 4]) } catch e { println(e.message) }  # corrupt data
```

## 4. openssl (hashes, HMAC, PBKDF2, secure random)

```vyron
import openssl

println(openssl.sha256("hello"))
# 2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824
println(openssl.md5("hello"), openssl.sha1("hello"))
println(openssl.sha512("hello"), openssl.sha3_256("hello"))
println(openssl.digest("blake2b512", "hello"))             # any OpenSSL digest name
println(openssl.sha256([104, 101, 108, 108, 111]))         # bytes work too

println(openssl.hmac_hex("sha256", "key", "The quick brown fox jumps over the lazy dog"))
# f7bc83f430538424b13298e6aa6fb143ef4d59a14946175997479dbc2d1a3cd8

let key = openssl.pbkdf2("password", "salt", 100000, 32)   # Int[] derived key
println(openssl.pbkdf2_hex("password", "salt", 1, 20, "sha1"))

println(openssl.random_hex(16))                            # 32 hex chars
println(openssl.random_int(1, 100))
println(openssl.constant_time_equal("abc", "abc"))         # true

try { openssl.digest("nope", "x") } catch e { println(e.message) }
println(openssl.version())
```
Password storage pattern: random 16-byte salt + `pbkdf2_hex(password, salt_bytes, 200000)`, store both.

## 5. curl (HTTP, HTTPS, files)

```vyron
import curl

let r = curl.get("https://example.com", ["Accept: text/html"])
println(r.status, r.ok(), r.content_type)
println(r.header("content-type"))          # case-insensitive, null if absent
println(len(r.body))

# JSON helpers
let created = curl.post_json("https://httpbin.org/post", {"name": "vy", "n": 2})
println(created.status, created.json()["json"]["name"])
let item = curl.get_json("https://httpbin.org/get")      # throws on HTTP >= 400

# other verbs
curl.put("https://httpbin.org/put", "raw body")
curl.delete("https://httpbin.org/delete")
println(curl.head("https://example.com").status)
curl.post("https://httpbin.org/post", "a=1&b=2", ["Content-Type: application/x-www-form-urlencoded"])

# options: timeout, connect_timeout, follow, max_redirects, verify, user_agent, user, ca_file, compressed
let slow = curl.get("https://example.com", [], {"timeout": 5, "follow": false, "user_agent": "my-app/1.0"})
let secured = curl.get("https://api.example.com", [], {"user": "name:password"})

curl.download("https://example.com/file.zip", "file.zip")

println(curl.query_string({"q": "two words", "n": 1}))     # q=two%20words&n=1
println(curl.escape("a b&c/é"))

try { curl.get("http://127.0.0.1:1/") } catch e { println(e.message) }
# curl: Couldn't connect to server (code 7) for http://127.0.0.1:1/
```
HTTP 404/500 do **not** throw — test `r.ok()`. Network/TLS failures do.

## 6. xml2

```vyron
import xml2

var doc = xml2.parse("<cfg v='1'><item id='a'>x &amp; y</item><item id='b'><deep>z</deep></item><empty/></cfg>")
println(doc.name, doc.attr("v"))                 # cfg 1
println(len(doc.children))                       # 3
for item in doc.all("item") { println(item.attr("id"), item.text) }
println(doc.all("item")[1].find("deep").text)    # z       (path: "a/b/c")
println(len(doc.descendants("deep")))            # 1
println(doc.find("nope"))                        # null

# build and write
var note = xml2.element("note", {"to": "m<e"}, "hi")
note.add_child(xml2.element("b", {}, "bold"))
note.set_attr("lang", "en")
println(note.render(2))
println(xml2.serialize(note))                    # adds the <?xml ...?> declaration

try { xml2.parse("<a><b></a>") } catch e { println(e.message) }
println(xml2.try_parse("<<", null))              # null
```
Entities are escaped/unescaped automatically.

## 7. png

```vyron
import png

println(png.info("photo.png"))                   # {width: 3, height: 2}
var img = png.read("photo.png")                  # always RGBA 8-bit
println(img.width, img.height, img.pixel(0, 0))  # [255, 0, 0, 255]

img.put(1, 1, [10, 20, 30])                      # alpha defaults to 255
var small = img.resize(32, 32)                   # nearest neighbour
small.grayscale().save("small_gray.png")
img.flip_horizontal().save("mirror.png")
img.crop(0, 0, 2, 2).save("corner.png")

var canvas = png.create(64, 64, [0, 0, 0, 255])
var y = 0
while y < 64 {
  var x = 0
  while x < 64 {
    if (x / 8 + y / 8) % 2 == 0 { canvas.put(x, y, [255, 255, 255, 255]) }
    x = x + 1
  }
  y = y + 1
}
canvas.save("checker.png")

png.write("raw.png", 2, 1, [255, 0, 0, 255, 0, 255, 0, 255])   # width, height, flat RGBA
try { png.read("missing.png") } catch e { println(e.message) }
```
`img.data` is the flat `Int[]` (R,G,B,A per pixel).

## 8. jpeg (inspection)

```vyron
import jpeg

let i = jpeg.info("photo.jpg")
println(i["width"], i["height"], i["components"], i["progressive"])
println(i["orientation"])                  # EXIF 1..8, 0 if none (6 = rotate 90° CW)
println(jpeg.is_jpeg("photo.jpg"), jpeg.needs_rotation("photo.jpg"))
```
For pixel access convert to PNG with an external tool and use `png`.

## 9. ffi — bind any shared library

```vyron
import ffi

# system math library
let m = ffi.find(["libm.so.6", "libm.so"])
let cos = m.bind("cos", "f64(f64)")
println(cos.call([0.0]))                         # 1

# libc
let c = ffi.find(["libc.so.6", "libc.so"])
println(c.bind("getpid", "i32()").call([]) > 0)  # true
println(c.bind("toupper", "i32(i32)").call([97]))  # 65

# strings: "cstr" args/returns
let strlen = c.bind("strlen", "u64(cstr)")
println(strlen.call(["héllo"]))                  # 6 (bytes)

# memory buffers and C structs
let buf = new ffi.Buffer(16)
buf.set_u32(0, 305419896)
println(buf.get_u32(0), buf.get(0))              # 305419896 120 (little endian)
buf.put([72, 105, 0])
println(buf.text())                              # Hi
buf.free()

# bytes <-> text, hex, whole-file bytes
println(ffi.to_bytes("héy"))                     # [104, 195, 169, 121]
println(ffi.from_bytes([104, 195, 169, 121]))
println(ffi.hex([1, 171, 255]))                  # 01abff
ffi.write_file_bytes("data.bin", [0, 1, 2, 255])
println(ffi.read_file_bytes("data.bin"))

# is a symbol there?
println(m.has("sin"), m.has("nope"))
```
Signature grammar: `result(arg,...)` with `void bool i8 u8 i16 u16 i32 u32 i64 u64 f32 f64 ptr cstr`.
Pass `buf.address` as a `ptr` argument; store `buf.raw` inside C structs.

**Template for wrapping a new library** (pattern used by every native module):
```vyron
package mylib
import ffi

class MyApi {
  public var lib: ffi.Library
  public var add: ffi.Func
  init() {
    this.lib = ffi.find(["libmylib.so"])
    this.add = this.lib.bind("my_add", "i32(i32,i32)")
  }
}

public sig add(a: Int, b: Int) -> Int {
  return new MyApi().add.call([a, b])
}
```
Give private classes unique names (e.g. `MyApi`, not `Api`) — duplicates across imported modules clash.

## 10. range

```vyron
import range

let r = range.of(0, 10, 3)                       # 0,3,6,9  (stop exclusive)
println(r.to_array(), r.length(), r.contains(6), r.sum())
println(range.closed(1, 5).sum())                # 15 (inclusive)
println(range.of(5, 0, -2).to_array())           # [5, 3, 1]
println(range.of(1, 6).map((x) => x * x))        # [1, 4, 9, 16, 25]
println(range.of(0, 100).filter((x) => x % 25 == 0))
println(range.of(1, 5).reduce((a, b) => a * b, 1))   # 24
println(range.of(0, 5).reversed().to_array())    # [4, 3, 2, 1, 0]
range.of(0, 3).each((i) => println(i))
```

## 11. base64 and hex

```vyron
import base64
import hex

println(base64.encode_text("hello"))             # aGVsbG8=
println(base64.decode_text("aGVsbG8="))
println(base64.encode([255, 254]))               # //4=
println(base64.encode_url([251, 255]))           # -_8  (URL-safe, unpadded)
println(base64.decode("aGVsbA"))                 # padding optional

println(hex.encode([1, 171, 255]))               # 01abff
println(hex.decode("01:ab ff"))                  # [1, 171, 255]
println(hex.encode_text("hi"), hex.decode_text("6869"))
println(hex.int_to_hex(255, 4), hex.hex_to_int("0xFF"))   # 00ff 255
```

## 12. random and uuid

```vyron
import random
import uuid

var rng = random.seeded(42)                      # reproducible sequence
println(rng.int_between(1, 6), rng.next_float())
println(rng.choice(["a", "b", "c"]))
println(rng.shuffle([1, 2, 3, 4, 5]))            # new array
println(rng.sample([1, 2, 3, 4, 5], 2))
println(rng.chance(0.25))

var any = random.system()                        # seeded from OpenSSL
println(random.secure_int(1, 100), random.secure_hex(8))

let id = uuid.v4()
println(id, uuid.is_valid(id), len(uuid.compact()))
```

## 13. csv

```vyron
import csv

println(csv.parse("a,b\n1,\"x,y\"\n"))           # [[a, b], [1, x,y]]
let recs = csv.records("name,age,s\nann,5,1.5\nbo,x,\n")
println(recs)       # [{name: ann, age: 5, s: 1.5}, {name: bo, age: x, s: }]
println(csv.format([["a", "b c"], [1, "q\"t,"]]))
csv.save("out.csv", [["h1", "h2"], ["1", "2"]])
println(csv.load("out.csv"))
println(csv.format_records(recs))                # header from first record
println(csv.parse("a;b\n1;2", ";"))              # custom delimiter
```

## 14. url

```vyron
import url

let p = url.parse("https://u:p@example.com:8080/a/b?x=1&y=two%20words#top")
println(p["scheme"], p["host"], p["port"], p["path"], p["query"]["y"], p["fragment"])
println(url.build({"scheme": "https", "host": "e.com", "path": "/p", "query": {"q": "a b"}}))
println(url.encode("a b&c é"), url.decode("a%20b%C3%A9"))
println(url.parse_query("a=1&b=x+y"))
println(url.join("https://e.com/a/b/c", "../d"))     # https://e.com/a/b/d
println(url.join("https://e.com/a/b", "/z"))         # https://e.com/z
```

## 15. text

```vyron
import text

println(text.pad_left("7", 3, "0"), text.pad_right("ab", 4, "."), text.center("hi", 8, "*"))
println(text.wrap("a long sentence here ok", 10))   # [a long, sentence, here ok]
println(text.title("hello big world"))
println(text.snake_case("HelloWorldFoo"), text.camel_case("hello_world_foo"))
println(text.pascal_case("my-var name"), text.kebab_case("fooBar"))
println(text.levenshtein("kitten", "sitting"))     # 3
println(text.glob("*.vy", "main.vy"), text.glob("a?c", "abd"))
println(text.truncate("abcdefghij", 6), text.count("banana", "an"), text.is_blank("  "))
```

## 16. log

```vyron
import log

var l = log.logger("app")                         # INFO
l.info("started")                                 # [INFO] app: started
l.debug("hidden")
l.level = log.DEBUG
l.debug("now shown")
var f = log.logger("svc", log.INFO, "svc.log")    # also appends to svc.log
f.warn("disk at 91%")
log.error("module-level helper")
```

## 17. unittest

```vyron
import unittest

var s = unittest.suite("demo")
s.test("adds", () => unittest.equal(1 + 1, 2))
s.test("fails", () => unittest.equal(1, 2, "one"))
s.test("throws", () => unittest.raises(() => int("x")))
s.test("floats", () => unittest.close(0.1 + 0.2, 0.3))
s.test("contains", () => unittest.contains([1, 2, 3], 2))
let ok = s.run()                                  # prints report, returns Bool
```
Output:
```
== demo ==
  ok    adds
  FAIL  fails -> one: expected 2 but got 1
  ok    throws
  ok    floats
  ok    contains
4 passed, 1 failed
```

## 18. args

```vyron
import args
import os

let r = args.parse(os.arguments(), ["-o", "--out"])   # options that take a value
println(r["positional"])
println(args.has(r, "verbose"), args.value(r, "o", "a.out"), args.int_value(r, "n", 1))
```
`prog a.vy --verbose -o out --n=3 -xy -- --lit` → positional `[a.vy, --lit]`,
flags `{verbose: true, o: out, n: 3, x: true, y: true}`.

---

## 19. Recipes that combine modules

### CSV → SQLite → JSON → gzip → hash (tested end to end)
```vyron
import csv
import sqlite
import json
import zlib
import openssl
import ffi

let rows = csv.records("name,score\nann,9.5\nbo,7\ncy,8.25\n")
var db = sqlite.open(":memory:")
db.exec("create table s(name text, score real)")
for r in rows { db.exec("insert into s values (?, ?)", [r["name"], r["score"]]) }
let top = db.query("select name, score from s order by score desc limit 2")
let doc = json.stringify(top)
let packed = zlib.gzip(ffi.to_bytes(doc))
println(doc)
println(ffi.from_bytes(zlib.gunzip(packed)) == doc)      # true
println(openssl.sha256(doc))
```

### Fetch JSON API → store → report
```vyron
import curl
import sqlite
import log

var l = log.logger("sync")
var db = sqlite.open("cache.db")
db.exec("create table if not exists posts(id integer primary key, title text)")
let posts = curl.get_json("https://jsonplaceholder.typicode.com/posts?_limit=5")
for p in posts { db.exec("insert or replace into posts values (?, ?)", [p["id"], p["title"]]) }
l.info("stored " + str(db.scalar("select count(*) from posts")) + " posts")
db.close()
```

### Verify a download
```vyron
import curl
import openssl
import ffi

curl.download("https://example.com/", "page.html")
let bytes = ffi.read_file_bytes("page.html")
println(openssl.sha256(bytes))
```

### Image thumbnail pipeline
```vyron
import png
var img = png.read("big.png")
var thumb = img.resize(img.width / 4, img.height / 4)
thumb.grayscale().save("thumb.png")
```

### Config loader with tests
```vyron
import json
import unittest

sig load_port(text: String) -> Int {
  return json.parse(text).get("port", 8080)
}
var s = unittest.suite("config")
s.test("default", () => unittest.equal(load_port("{}"), 8080))
s.test("explicit", () => unittest.equal(load_port("{\"port\": 9}"), 9))
s.run()
```

---

## 21. net (TCP sockets and HTTP server)

```vyron
import net

# client
let c = net.connect("example.com", 80, 5)              # host, port, timeout seconds
c.send("GET / HTTP/1.0\r\nHost: example.com\r\n\r\n")
println(c.recv(4096))
c.close()

# raw server
let server = net.listen("127.0.0.1", 0)                # port 0 = pick a free port
println(server.port)
let client = server.accept()                            # blocks
client.send("hello\n")
println(client.read_line())
client.close()
server.close()

# HTTP server (handler returns a String or {status, headers, body})
import exception
sig handle(req) {
  if req["path"] == "/boom" { throw new exception.RuntimeException("bad") }   # becomes HTTP 500
  return {"status": 200, "headers": {"X-App": "vy"}, "body": req["method"] + " " + req["path"] + " " + req["body"]}
}
net.http_serve("127.0.0.1", 8080, handle)               # forever; pass a count to stop after N requests
```
Requests are dicts: `method`, `path`, `query_string`, `version`, `headers` (lower-case keys), `body`.
IPv4, blocking, one connection at a time. Use a named `sig` for the handler (a lambda whose body starts with `{` is parsed as a block).

## 22. regex

```vyron
import regex

let re = regex.compile("(\\d+)-(\\d+)")
let m = re.search("call 555-1234 now")
println(m.text, m.group(1), m.group(2), m.start, m.end)   # 555-1234 555 1234 5 13
println(re.test("no digits"))                              # false
println(regex.compile("[a-z]+").find_all("ab 12 cd"))      # [ab, cd]
println(regex.compile("(\\w+)@(\\w+)").replace_all("a@b c@d", "$2:$1"))   # b:a d:c
println(regex.compile("\\s*,\\s*").split("a , b,c"))       # [a, b, c]
println(regex.compile("hello", true).test("HeLLo"))        # case-insensitive
println(regex.find_all("<.+?>", "<a><b>"))                 # lazy: [<a>, <b>]
println(regex.escape("1+1=2"))                             # 1\\+1=2
```
Syntax: `. [abc] [^a-z] \d \w \s \D \W \S \b \B ^ $ | ( ) (?: ) * + ? {n,m}` (+ `?` for lazy).

## 23. String.format and friends (core change)

```vyron
println("{} + {} = {}".format(1, 2, 3))        # 1 + 2 = 3
println("{1}{0}{1}".format("a", "b"))          # bab
println("{{literal}} {}".format("x"))          # {literal} x
println("hello".slice(2))                       # llo   (end optional)
println("a" + 'b' + 'c')                        # abc
import math
println(math.abs(-3), math.min(2, 3), math.max(2, 3))
```

## 24. web (routing, JSON APIs)

```vyron
import web

var app = web.app()                                   # var: routes are added to it

sig hello(req) { return web.text("hello " + req["params"]["name"]) }
sig add(req) {
  let b = req["json"]                                 # parsed when Content-Type is JSON
  return web.json({"sum": b["a"] + b["b"]}, 201)
}
app.on_get("/hello/:name", hello)                     # :name path parameter, *rest wildcard
app.on_post("/add", add)
app.serve("127.0.0.1", 8080)                          # blocks; pass a count to stop after N requests
```
`curl -d '{"a":2,"b":3}' -H 'Content-Type: application/json' localhost:8080/add` → `{"sum":5}`.
Unknown path → 404, wrong method → 405, handler exception → 500, bad JSON → 400.
Request dict: `method path query_string query params headers body json`.

## 25. Printing objects, throwing text

```vyron
class P {
  public var n: Int = 3
  public sig to_string(indent: Int = 0) -> String { return "P(" + str(this.n) + ")" }
}
println(new P())            # P(3)   -- to_string() is used by println, str() and "+"
throw "boom"                # raises RuntimeException("boom")
```

## 20. Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `ffi: cannot load any of [...]` | Library not found. Set `VYRON_FFI_PATH=/dir/with/lib` or `VYRON_STDLIB_ROOT=.../std`. |
| `cannot assign to field ... through a let binding` / `Cannot mutate an immutable value` | The object is held by `let` (deeply immutable). Declare it with `var`. |
| `Cannot mutate a deeply immutable value` | Copy into a `var` array/dict first. |
| `Invalid operands for '+'` on chars | `char + char` now concatenates; for other mixes use `str(x)`. |
| `Wrong argument count for method` on omitted default args | Fixed in this runtime (defaults are filled for dynamic calls). |
| `Field 'x' expects Api, got ...` | Fixed in this runtime (bare class names resolve inside their own module). On older runtimes give private classes unique names. |
| Crash right after a native call | Wrong signature (argument count/size). Check the C header. |
| Slow on huge buffers | Byte transfer is per-element Vyron work; process in chunks. |


## 26. Class-bound literals and reflection

```vyron
import classlib
import modulelib

class Counter {
  public var value: Int
  public static var created: Int = 0
  init() { Counter.created += 1; this.value = 10 }
  public sig increment() -> Int {
    if (this.value == null) this.value = 0
    this.value += 1
    return this.value
  }
  public sig to_string() -> String { return "Counter.init" }
}

var receiver = Counter.blank         # fresh instance; no constructor
println(receiver)                    # Counter.init via to_string()
println(receiver.increment())        # 1 (class-bound field storage)
println(Counter.created)             # 0
var object = new Counter()           # real allocation and constructor call
println(object.value)                # 10

let metadata = Counter.class         # classlib.Class when classlib is imported
let field = metadata.get_field("value")
field.set_accessible(true)            # required for non-public fields
field.set(receiver, 20)
println(field.get(receiver))
```

`Type.blank` (no parentheses) evaluates to a **new, independent instance** of
`Type` on every use, allocated directly with no constructor call. Declared
field defaults and field initializers do run, so fields are never half-built:
`Int` fields are `0`, `Float` `0.0`, `Bool` `false`, `String` `""`, fields with
an initializer get that value, and only nullable/reference fields start as
`null`. The constructor (`init(...)`) is **not** run. Use `new Type(...)` when
the constructor must run. Each evaluation is separate: state set on one
`Type.blank` is not visible through another, so keep the value in a variable.
A value-less helper called on it (`Type.blank.with(...)`) yields the receiver.
Static members and constructors are not reachable through it. `Type.init` was
renamed to `Type.blank` and is now a compile error (`VY3208`). Instance methods dispatch through the ordinary VM method lookup and KyronJIT
method-call path.

When `classlib` is imported, `.class` returns a `classlib.Class` object with
`Field` and `Method` descriptors. When `modulelib` is imported,
`modulelib.describe(name)` returns a `modulelib.Module` object with
`Variable` descriptors. Private/protected/internal reflection operations are
denied until the corresponding descriptor's `set_accessible(true)` is called;
the VM validates access against bytecode metadata. Constructors cannot be
called through `.blank` or reflective `Method.call`.
