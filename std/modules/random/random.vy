# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package random

# random - fast seeded PRNG (xorshift32) plus secure helpers.
#
#   import random
#   var rng = random.seeded(42)            # reproducible
#   println(rng.int_between(1, 6))         # dice
#   println(rng.choice(["a", "b", "c"]))
#   println(rng.shuffle([1, 2, 3, 4]))
#   println(random.secure_int(1, 100))     # from OpenSSL RAND_bytes
#
# Use `var` for generators (their state changes on every call).

import openssl

public class Random {
  public var state: Int = 2463534242

  init(seed: Int) {
    var s = seed & 4294967295
    if s == 0 { s = 2463534242 }
    this.state = s
  }

  public sig next_u32() -> Int {
    var x = this.state
    x = x ^ ((x << 13) & 4294967295)
    x = x ^ (x >> 17)
    x = x ^ ((x << 5) & 4294967295)
    this.state = x
    return x
  }

  # Float in [0, 1).
  public sig next_float() -> Float {
    return float(this.next_u32()) / 4294967296.0
  }

  # Int in [low, high] inclusive.
  public sig int_between(low: Int, high: Int) -> Int {
    if high < low { return low }
    return low + this.next_u32() % (high - low + 1)
  }

  public sig chance(probability: Float) -> Bool {
    return this.next_float() < probability
  }

  public sig choice(items) {
    return items[this.next_u32() % len(items)]
  }

  # New shuffled copy (Fisher-Yates).
  public sig shuffle(items) {
    var out = []
    for x in items { out.add(x) }
    var i = len(out) - 1
    while i > 0 {
      let j = this.next_u32() % (i + 1)
      let t = out[i]
      out[i] = out[j]
      out[j] = t
      i = i - 1
    }
    return out
  }

  public sig sample(items, count: Int) {
    let mixed = this.shuffle(items)
    var out = []
    var i = 0
    while i < count && i < len(mixed) {
      out.add(mixed[i])
      i = i + 1
    }
    return out
  }
}

public sig seeded(seed: Int) -> Random {
  return new Random(seed)
}

public sig system() -> Random {
  return new Random(openssl.random_int(1, 4294967295))
}

public sig secure_int(low: Int, high: Int) -> Int {
  return openssl.random_int(low, high)
}

public sig secure_hex(bytes: Int = 16) -> String {
  return openssl.random_hex(bytes)
}
