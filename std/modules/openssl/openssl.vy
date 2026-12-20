# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package openssl

# openssl - hashing, HMAC, key derivation and secure random through libcrypto.
#
#   import openssl
#   println(openssl.sha256("hello"))                       # hex string
#   println(openssl.hmac_hex("sha256", "key", "message"))
#   println(openssl.random_hex(16))                        # 32 hex chars
#   let key = openssl.pbkdf2("password", "salt", 100000, 32)   # Int[] bytes
#
# `data` and `key` may be a String or an Int[] of bytes. Digest functions
# ending in `_bytes` return Int[]; the others return lowercase hex.

import ffi

class OpensslApi {
  public var lib: ffi.Library
  public var by_name: ffi.Func
  public var digest_text: ffi.Func
  public var digest_raw: ffi.Func
  public var hmac_text: ffi.Func
  public var hmac_raw: ffi.Func
  public var rand: ffi.Func
  public var pbkdf2_fn: ffi.Func

  init() {
    this.lib = ffi.find(["libcrypto.so", "libcrypto.so.3", "libcrypto.so.1.1", "libcrypto.dylib"])
    this.by_name = this.lib.bind("EVP_get_digestbyname", "ptr(cstr)")
    this.digest_text = this.lib.bind("EVP_Digest", "i32(cstr,u64,ptr,ptr,ptr,ptr)")
    this.digest_raw = this.lib.bind("EVP_Digest", "i32(ptr,u64,ptr,ptr,ptr,ptr)")
    this.hmac_text = this.lib.bind("HMAC", "ptr(ptr,cstr,i32,cstr,u64,ptr,ptr)")
    this.hmac_raw = this.lib.bind("HMAC", "ptr(ptr,ptr,i32,ptr,u64,ptr,ptr)")
    this.rand = this.lib.bind("RAND_bytes", "i32(ptr,i32)")
    this.pbkdf2_fn = this.lib.bind("PKCS5_PBKDF2_HMAC", "i32(cstr,i32,ptr,i32,i32,ptr,i32,ptr)")
  }
}

public sig version() -> String {
  return new OpensslApi().lib.bind("OpenSSL_version", "cstr(i32)").call([0])
}

sig find_md(api: OpensslApi, name: String) -> Int {
  let md = api.by_name.call([name])
  if md == 0 { ffi.fail("openssl: unknown digest '" + name + "'") }
  return md
}

# Digest of text or bytes, as Int[] bytes. Names: md5 sha1 sha224 sha256 sha384
# sha512 sha3-256 sha3-512 blake2b512 ripemd160 ...
public sig digest_bytes(name: String, data) -> Int[] {
  let api = new OpensslApi()
  let md = find_md(api, name)
  let out = new ffi.Buffer(64)
  let size = new ffi.Buffer(8)
  var rc = 0
  if is_string(data) {
    rc = api.digest_text.call([data, ffi.byte_length(data), out.address, size.address, md, 0])
  } else {
    let input = ffi.buffer_of(data)
    rc = api.digest_raw.call([input.address, len(data), out.address, size.address, md, 0])
    input.free()
  }
  if rc != 1 { ffi.fail("openssl: digest failed") }
  var result = out.bytes(size.get_u32(0))
  out.free()
  size.free()
  return result
}

public sig digest(name: String, data) -> String {
  return ffi.hex(digest_bytes(name, data))
}

public sig md5(data) -> String { return digest("md5", data) }
public sig sha1(data) -> String { return digest("sha1", data) }
public sig sha256(data) -> String { return digest("sha256", data) }
public sig sha384(data) -> String { return digest("sha384", data) }
public sig sha512(data) -> String { return digest("sha512", data) }
public sig sha3_256(data) -> String { return digest("sha3-256", data) }

sig as_bytes(value) -> Int[] {
  if is_string(value) { return ffi.to_bytes(value) }
  return value
}

public sig hmac_bytes(name: String, key, data) -> Int[] {
  let api = new OpensslApi()
  let md = find_md(api, name)
  let out = new ffi.Buffer(64)
  let size = new ffi.Buffer(8)
  let key_bytes = as_bytes(key)
  let data_bytes = as_bytes(data)
  let k = ffi.buffer_of(key_bytes)
  let d = ffi.buffer_of(data_bytes)
  let result = api.hmac_raw.call([md, k.address, len(key_bytes), d.address, len(data_bytes), out.address, size.address])
  if result == 0 { ffi.fail("openssl: HMAC failed") }
  var mac = out.bytes(size.get_u32(0))
  out.free()
  size.free()
  k.free()
  d.free()
  return mac
}

public sig hmac_hex(name: String, key, data) -> String {
  return ffi.hex(hmac_bytes(name, key, data))
}

# Cryptographically secure random bytes.
public sig random_bytes(count: Int) -> Int[] {
  let api = new OpensslApi()
  let buffer = new ffi.Buffer(count + 1)
  if api.rand.call([buffer.address, count]) != 1 { ffi.fail("openssl: RAND_bytes failed") }
  var result = buffer.bytes(count)
  buffer.free()
  return result
}

public sig random_hex(count: Int) -> String {
  return ffi.hex(random_bytes(count))
}

# Uniform random Int in [low, high] (inclusive) from secure bytes.
public sig random_int(low: Int, high: Int) -> Int {
  if high < low { ffi.fail("openssl: random_int needs low <= high") }
  let span = high - low + 1
  let bytes = random_bytes(7)
  var n = 0
  for b in bytes { n = n * 256 + b }
  return low + n % span
}

# PBKDF2-HMAC key derivation (default HMAC-SHA256). Returns Int[].
public sig pbkdf2(password: String, salt, iterations: Int = 100000, length: Int = 32, algorithm: String = "sha256") -> Int[] {
  let api = new OpensslApi()
  let md = find_md(api, algorithm)
  let salt_bytes = as_bytes(salt)
  let s = ffi.buffer_of(salt_bytes)
  let out = new ffi.Buffer(length + 1)
  let rc = api.pbkdf2_fn.call([password, ffi.byte_length(password), s.address, len(salt_bytes), iterations, md, length, out.address])
  if rc != 1 { ffi.fail("openssl: PBKDF2 failed") }
  var key = out.bytes(length)
  s.free()
  out.free()
  return key
}

public sig pbkdf2_hex(password: String, salt, iterations: Int = 100000, length: Int = 32, algorithm: String = "sha256") -> String {
  return ffi.hex(pbkdf2(password, salt, iterations, length, algorithm))
}

# Compare two byte arrays / strings without early exit.
public sig constant_time_equal(a, b) -> Bool {
  let x = as_bytes(a)
  let y = as_bytes(b)
  if len(x) != len(y) { return false }
  var diff = 0
  var i = 0
  while i < len(x) {
    diff = diff | (x[i] ^ y[i])
    i = i + 1
  }
  return diff == 0
}
