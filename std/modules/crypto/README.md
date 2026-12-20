# crypto

OpenSSL EVP digest, HMAC, secure random bytes, and Base64 using `libcrypto.so`.

```vy
import crypto
let hash = crypto.sha256("message")
let mac = crypto.hmac_sha256("message", "secret key")
let nonce = crypto.random_bytes(32)
let b64 = crypto.base64_encode(nonce)
let decoded = crypto.base64_decode(b64)
```

Prefer SHA-256/SHA-384/SHA-512 and HMAC-SHA-256 for new designs. MD5 and SHA-1 are exposed for legacy interoperability only, not for password storage or collision-resistant security. Password hashing should use a dedicated KDF (Argon2id, scrypt, or PBKDF2) with per-password salts and calibrated work factors; this module does not currently provide a password KDF.
