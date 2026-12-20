# random

Seeded PRNG and secure random helpers.

```
import random
```

random - fast seeded PRNG (xorshift32) plus secure helpers.

  import random
  var rng = random.seeded(42)            # reproducible
  println(rng.int_between(1, 6))         # dice
  println(rng.choice(["a", "b", "c"]))
  println(rng.shuffle([1, 2, 3, 4]))
  println(random.secure_int(1, 100))     # from OpenSSL RAND_bytes

Use `var` for generators (their state changes on every call).

## Public API

- `public class Random`
- `public sig seeded(seed: Int) -> Random`
- `public sig system() -> Random`
- `public sig secure_int(low: Int, high: Int) -> Int`
- `public sig secure_hex(bytes: Int = 16) -> String`
