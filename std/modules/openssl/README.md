# openssl

Hashes (md5..sha3), HMAC, PBKDF2 and secure random via libcrypto.

```
import openssl
```

openssl - hashing, HMAC, key derivation and secure random through libcrypto.

  import openssl
  println(openssl.sha256("hello"))                       # hex string
  println(openssl.hmac_hex("sha256", "key", "message"))
  println(openssl.random_hex(16))                        # 32 hex chars
  let key = openssl.pbkdf2("password", "salt", 100000, 32)   # Int[] bytes

`data` and `key` may be a String or an Int[] of bytes. Digest functions
ending in `_bytes` return Int[]; the others return lowercase hex.

## Public API

- `public sig version() -> String`
- `public sig digest_bytes(name: String, data) -> Int[]`
- `public sig digest(name: String, data) -> String`
- `public sig md5(data) -> String { return digest("md5", data) }`
- `public sig sha1(data) -> String { return digest("sha1", data) }`
- `public sig sha256(data) -> String { return digest("sha256", data) }`
- `public sig sha384(data) -> String { return digest("sha384", data) }`
- `public sig sha512(data) -> String { return digest("sha512", data) }`
- `public sig sha3_256(data) -> String { return digest("sha3-256", data) }`
- `public sig hmac_bytes(name: String, key, data) -> Int[]`
- `public sig hmac_hex(name: String, key, data) -> String`
- `public sig random_bytes(count: Int) -> Int[]`
- `public sig random_hex(count: Int) -> String`
- `public sig random_int(low: Int, high: Int) -> Int`
- `public sig pbkdf2(password: String, salt, iterations: Int = 100000, length: Int = 32, algorithm: String = "sha256") -> Int[]`
- `public sig pbkdf2_hex(password: String, salt, iterations: Int = 100000, length: Int = 32, algorithm: String = "sha256") -> String`
- `public sig constant_time_equal(a, b) -> Bool`
