# Vyron standard library — ecosystem edition (0.9.9-beta.2)

This is the standard-library tree bundled with Vyron 0.9.9-beta.2. Most ecosystem
modules are implemented in Vyron on top of `cffi`; a few runtime-facing
facilities such as class and module reflection use native VM entry points. The
shared libraries staged in `std/native/<arch>/` (libz, libsqlite3, libcrypto,
libssl, libcurl, libpng, libjpeg, libxml2) are called directly.

## Install

```sh
cd ~/VyProject            # your source tree
mv std std.old            # keep a backup
unzip /path/to/std.zip    # creates ./std
```
Rebuild/package as usual (`./build.sh`). Existing modules, native `.so` files and
caches are unchanged; only new/completed modules were added.

## New and completed modules

| Module | Backend | What it gives you |
|---|---|---|
| `ffi` | cffi | find/load libraries (staged `std/native/<arch>` first, then system), bind functions, `Buffer`, bytes<->text, file bytes |
| `zlib` | libz | compress/decompress, gzip, raw deflate, CRC32, Adler32, `.gz` files |
| `sqlite` | libsqlite3 | SQL with `?` parameters, rows as dicts, transactions, scripts |
| `openssl` | libcrypto | md5/sha1/sha2/sha3 digests, HMAC, PBKDF2, secure random |
| `curl` | libcurl | GET/POST/PUT/DELETE/HEAD, JSON helpers, headers, downloads, TLS |
| `xml2` | libxml2 | parse XML to an `Element` tree, build and write XML |
| `png` | libpng | read/write PNG, pixel access, resize/crop/flip/grayscale |
| `jpeg` | pure Vyron | size, components, progressive flag, EXIF orientation |
| `json` | pure Vyron | parse/stringify/pretty/load/save |
| `range` | pure Vyron | step ranges with map/filter/reduce/sum |
| `base64`, `hex` | pure Vyron | encodings for byte arrays and text |
| `random`, `uuid` | pure + libcrypto | seeded PRNG, secure random, UUID v4 |
| `csv`, `url`, `text` | pure Vyron | CSV, URLs, string helpers |
| `log`, `unittest`, `args` | pure Vyron | logging, tests, command-line parsing |
| `net` | libc sockets via ffi | TCP client/server, small HTTP server |
| `regex` | pure Vyron | regular expressions: search, find_all, replace, split, groups |
| `classlib` | VM reflection | `Class`, `Field`, `Method` descriptors with guarded private access |
| `modulelib` | VM reflection | `Module` and `Variable` descriptors with guarded private access |
| `vyra` | `web` + `json` | Vyron web UIs, Compose-style (`vyra.serve`, `vyra.site`) or node functions; no hand-written HTML/CSS/JS |
| `web` | `net` + `json` | routing, path params, JSON APIs, small HTTP services |

Each module folder has its own `README.md` with the full public API.

## Quick tour

```vyron
import json
import sqlite
import curl
import zlib
import openssl

var db = sqlite.open(":memory:")
db.exec("create table t(k text, v real)")
db.exec("insert into t values (?, ?)", ["pi", 3.14159])
println(json.pretty(db.query("select * from t")))

let page = curl.get("https://example.com")
println(page.status, len(page.body))
println(openssl.sha256(page.body))
println(len(zlib.compress(page.body)))
```

## How native libraries are found

`ffi.find(["libz.so", "libz.so.1"])` searches, in order:
1. `$VYRON_FFI_PATH` (colon separated directories),
2. `std/native/<arch>/` under `$VYRON_STDLIB_ROOT`, `$VYRON_STDLIB`, `<exe>/../std`,
   `<exe>/../share/vyron/std`, `<exe>/std`, `./std`,
3. the system loader (`dlopen` by name).

If a module reports "cannot load any of [...]", set `VYRON_FFI_PATH` or
`VYRON_STDLIB_ROOT` to the right directory.

## Conventions

- Binary data is an `Int[]` of 0..255. Text passes through `cstr` and is UTF-8.
- Failures throw `RuntimeException`; catch with `catch e` and read `e.message`.
- `throw "text"` raises `RuntimeException("text")`; any `exception.Exception` subclass can be thrown too.
- `println(obj)`, `str(obj)` and `".." + obj` call the class's `to_string()` when it has one.
- `Type.blank` is a fresh instance with field defaults and initializers applied but no constructor run (see the README section on `.blank`). `new Type(...)` also runs the constructor. See `modules/classlib/README.md`.
- HTTP error statuses do not throw (check `r.ok()`); network failures do.
- `let` makes an object **deeply immutable**. Changing it now fails loudly:
  `a.f = v` is a compile error (VY3111) and a method that mutates a `let` object
  raises "Cannot mutate an immutable value". Hold stateful objects
  (`sqlite.Database`, `png.Image`, `xml2.Element`, `random.Random`,
  `unittest.Suite`) in `var`.
- `abs/min/max/round/floor/ceil/pow/sqrt` live in `import math`.

## Language notes (0.9.9-beta.2)

- Lambdas use `=>`; a lambda body that starts with `{` is a block, so return dicts from a named `sig`.
- `"{} {}".format(a, b)`, `s.slice(a)` and `'a' + 'b'` all work.
- `cffi` pointers: an allocated buffer has a checked *handle* (`Buffer.address`,
  pass as `ptr` argument) and a machine address (`Buffer.raw`, store in C structs).
- `curl_easy_setopt` is variadic; it is bound with fixed signatures, which is
  valid on Linux/Android ARM64 and x86-64.

## Limits

- `jpeg` does not decode pixels (libjpeg's struct API is version specific and
  aborts the process on errors); convert to PNG and use `png`.
- `xml2` returns text as UTF-8 strings; memory returned by libxml2 accessors
  is small and not freed individually (documents are freed).
- Per-byte conversions between `Int[]` and C memory are O(n) Vyron operations:
  fine for KBs–few MBs, not for hundreds of MB.
- All modules were tested on x86-64 Linux against system libraries; the same
  calls target the aarch64 libraries staged in `std/native/aarch64`.

## Toward VDK

`ffi` is the foundation for wrapping any `.so`: `ffi.find`, `lib.bind(name, sig)`,
`Buffer`. A new binding is usually 50–150 lines of Vyron; see `std/modules/zlib`
and `std/modules/sqlite` as templates.
