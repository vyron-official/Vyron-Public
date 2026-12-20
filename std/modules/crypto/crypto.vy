# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package crypto
import exception

# OpenSSL 3 one-shot cryptographic primitives through CFFI.
# Data-oriented APIs accept and return Int[] byte arrays. String helpers encode
# their input as UTF-8 before passing it to libcrypto.

import cffi
import encoding
import native_lib

private var __library: Int = 0
private var __digest_by_name: Int = 0
private var __digest: Int = 0
private var __hmac: Int = 0
private var __random: Int = 0
private var __encode: Int = 0
private var __decode: Int = 0
private var __version: Int = 0
private var __version_num: Int = 0

private sig __ensure_loaded() -> Void {
  if __library != 0 { return null }
  __library = native_lib.open_library("libcrypto.so")
  __digest_by_name = cffi.bind(__library, "EVP_get_digestbyname", "ptr(cstr)")
  __digest = cffi.bind(__library, "EVP_Digest", "i32(ptr,size_t,ptr,ptr,ptr,ptr)")
  __hmac = cffi.bind(__library, "HMAC", "ptr(ptr,ptr,i32,ptr,size_t,ptr,ptr)")
  __random = cffi.bind(__library, "RAND_bytes", "i32(ptr,i32)")
  __encode = cffi.bind(__library, "EVP_EncodeBlock", "i32(ptr,ptr,i32)")
  __decode = cffi.bind(__library, "EVP_DecodeBlock", "i32(ptr,ptr,i32)")
  __version = cffi.bind(__library, "OpenSSL_version", "cstr(i32)")
  __version_num = cffi.bind(__library, "OpenSSL_version_num", "ulong()")
}

private sig __allocate(bytes: Int[]) -> Int {
  let handle = cffi.alloc(len(bytes) > 0 ? len(bytes) : 1)
  for i in range(len(bytes)) {
    let byte = bytes[i]
    if byte < 0 || byte > 255 {
      cffi.free(handle)
      throw new exception.TypeException("crypto expects byte values in 0..255")    }
    cffi.write(handle, "u8", byte, i)
  }
  return handle
}

private sig __read(handle: Int, count: Int) -> Int[] {
  let output = []
  for i in range(count) { output.add(cffi.read(handle, "u8", i)) }
  return output
}

private sig __digest_bytes(data: Int[], algorithm: String) -> Int[] {
  __ensure_loaded()
  let normalized = algorithm.lower()
  if normalized != "sha1" && normalized != "sha224" && normalized != "sha256" &&
     normalized != "sha384" && normalized != "sha512" && normalized != "md5" {
    throw new exception.ArgumentException("Unsupported digest algorithm: " + algorithm)  }
  let source = __allocate(data)
  let output = cffi.alloc(64)
  let output_length = cffi.alloc(4)
  let method = cffi.call(__digest_by_name, [normalized])
  if method == 0 {
    cffi.free(source)
    cffi.free(output)
    cffi.free(output_length)
    throw new exception.RuntimeException("OpenSSL does not provide digest: " + normalized)  }
  cffi.write(output_length, "u32", 0, 0)
  let status = cffi.call(__digest, [source, len(data), output, output_length, method, 0])
  if status != 1 {
    cffi.free(source)
    cffi.free(output)
    cffi.free(output_length)
    throw new exception.RuntimeException("EVP_Digest failed for " + normalized)  }
  let result_length = cffi.read(output_length, "u32", 0)
  let result = __read(output, result_length)
  cffi.free(source)
  cffi.free(output)
  cffi.free(output_length)
  return result
}

public sig digest(data: Int[], algorithm: String = "sha256") -> Int[] {
  return __digest_bytes(data, algorithm)
}

public sig digest_hex(data: Int[], algorithm: String = "sha256") -> String {
  return encoding.hex_encode(__digest_bytes(data, algorithm))
}

public sig sha1(value: String) -> String { return digest_hex(encoding.utf8_encode(value), "sha1") }
public sig sha224(value: String) -> String { return digest_hex(encoding.utf8_encode(value), "sha224") }
public sig sha256(value: String) -> String { return digest_hex(encoding.utf8_encode(value), "sha256") }
public sig sha384(value: String) -> String { return digest_hex(encoding.utf8_encode(value), "sha384") }
public sig sha512(value: String) -> String { return digest_hex(encoding.utf8_encode(value), "sha512") }
public sig md5(value: String) -> String { return digest_hex(encoding.utf8_encode(value), "md5") }

public sig hmac(data: Int[], key: Int[], algorithm: String = "sha256") -> Int[] {
  __ensure_loaded()
  let normalized = algorithm.lower()
  if normalized != "sha1" && normalized != "sha224" && normalized != "sha256" &&
     normalized != "sha384" && normalized != "sha512" && normalized != "md5" {
    throw new exception.ArgumentException("Unsupported HMAC digest algorithm: " + algorithm)  }
  if len(key) > 2147483647 { throw new exception.ArgumentException("HMAC key is too large")}
  let method = cffi.call(__digest_by_name, [normalized])
  if method == 0 { throw new exception.RuntimeException("OpenSSL does not provide digest: " + normalized)}
  let key_buffer = __allocate(key)
  let data_buffer = __allocate(data)
  let output = cffi.alloc(64)
  let output_length = cffi.alloc(4)
  cffi.write(output_length, "u32", 0, 0)
  let result_pointer = cffi.call(__hmac, [method, key_buffer, len(key), data_buffer, len(data), output, output_length])
  if result_pointer == 0 {
    cffi.free(key_buffer)
    cffi.free(data_buffer)
    cffi.free(output)
    cffi.free(output_length)
    throw new exception.RuntimeException("OpenSSL HMAC failed")  }
  let result_length = cffi.read(output_length, "u32", 0)
  let result = __read(output, result_length)
  cffi.free(key_buffer)
  cffi.free(data_buffer)
  cffi.free(output)
  cffi.free(output_length)
  return result
}

public sig hmac_sha256(value: String, key: String) -> String {
  return encoding.hex_encode(hmac(encoding.utf8_encode(value), encoding.utf8_encode(key), "sha256"))
}

public sig random_bytes(count: Int) -> Int[] {
  __ensure_loaded()
  if count < 0 || count > 1048576 { throw new exception.ArgumentException("random_bytes count must be 0..1 MiB")}
  if count == 0 { return [] }
  let output = cffi.alloc(count)
  let status = cffi.call(__random, [output, count])
  if status != 1 {
    cffi.free(output)
    throw new exception.RuntimeException("OpenSSL RAND_bytes failed")  }
  let result = __read(output, count)
  cffi.free(output)
  return result
}

public sig base64_encode(data: Int[]) -> String {
  __ensure_loaded()
  if len(data) > 2147483647 { throw new exception.ArgumentException("base64 input is too large")}
  let source = __allocate(data)
  let capacity = ((len(data) + 2) / 3) * 4 + 1
  let output = cffi.alloc(capacity)
  let written = cffi.call(__encode, [output, source, len(data)])
  if written < 0 {
    cffi.free(source)
    cffi.free(output)
    throw new exception.RuntimeException("OpenSSL base64 encoding failed")  }
  let bytes = __read(output, written)
  let result = __ascii_string(bytes)
  cffi.free(source)
  cffi.free(output)
  return result
}

public sig base64_decode(value: String) -> Int[] {
  __ensure_loaded()
  let input_bytes = encoding.utf8_encode(value)
  if len(input_bytes) % 4 != 0 { throw new exception.ArgumentException("base64 input length must be divisible by four")}
  if len(input_bytes) > 2147483647 { throw new exception.ArgumentException("base64 input is too large")}
  let source = __allocate(input_bytes)
  let capacity = (len(input_bytes) / 4) * 3 + 1
  let output = cffi.alloc(capacity)
  let written = cffi.call(__decode, [output, source, len(input_bytes)])
  if written < 0 {
    cffi.free(source)
    cffi.free(output)
    throw new exception.RuntimeException("OpenSSL rejected the base64 input")  }
  var actual = written
  if len(input_bytes) > 0 && input_bytes[len(input_bytes) - 1] == 61 { actual = actual - 1 }
  if len(input_bytes) > 1 && input_bytes[len(input_bytes) - 2] == 61 { actual = actual - 1 }
  let result = __read(output, actual)
  cffi.free(source)
  cffi.free(output)
  return result
}

private sig __ascii_string(bytes: Int[]) -> String {
  # This routine maps ASCII bytes through a fixed printable table. EVP base64
  # output is always printable ASCII, so no lossy numeric conversion is used.
  let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/="
  var output = ""
  for byte in bytes {
    if byte < 43 || byte > 122 { throw new exception.ArgumentException("unexpected non-ASCII byte in base64 output")}
    let ch = __base64_char(byte)
    output = output + ch
  }
  return output
}

private sig __base64_char(code: Int) -> String {
  let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/="
  if code >= 65 && code <= 90 { return alphabet[code - 65] }
  if code >= 97 && code <= 122 { return alphabet[code - 71] }
  if code >= 48 && code <= 57 { return alphabet[code + 4] }
  if code == 43 { return "+" }
  if code == 47 { return "/" }
  if code == 61 { return "=" }
  throw new exception.ArgumentException("invalid base64 output byte")}

public sig openssl_version() -> String {
  __ensure_loaded()
  return cffi.call(__version, [0])
}

public sig openssl_version_number() -> Int {
  __ensure_loaded()
  return cffi.call(__version_num, [])
}

public sig close() -> Bool {
  if __library == 0 { return false }
  for handle in [__digest_by_name, __digest, __hmac, __random, __encode, __decode, __version, __version_num] {
    if handle != 0 { cffi.unbind(handle) }
  }
  let result = cffi.close(__library)
  if result {
    __library = 0
    __digest_by_name = 0
    __digest = 0
    __hmac = 0
    __random = 0
    __encode = 0
    __decode = 0
    __version = 0
    __version_num = 0
  }
  return result
}
