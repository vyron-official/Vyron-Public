# unittest

Tiny unit-test runner and assertions.

```
import unittest
```

unittest - tiny test runner with assertions.

  import unittest
  var suite = unittest.suite("math")
  suite.test("adds", () => unittest.equal(1 + 1, 2))
  suite.test("fails", () => unittest.equal(1, 2, "one is not two"))
  suite.test("throws", () => unittest.raises(() => int("x")))
  let ok = suite.run()                  # prints a report, returns true if all passed

Assertions throw on failure: equal, not_equal, truthy, falsy, is_null,
close (floats), contains, raises.

## Public API

- `public sig fail(message: String)`
- `public sig equal(actual, expected, message: String = "")`
- `public sig not_equal(actual, other, message: String = "")`
- `public sig truthy(value, message: String = "expected a true value")`
- `public sig falsy(value, message: String = "expected a false value")`
- `public sig is_null(value, message: String = "expected null")`
- `public sig close(actual: Float, expected: Float, tolerance: Float = 0.000001)`
- `public sig contains(container, item)`
- `public sig raises(action)`
- `public class Suite`
- `public sig suite(name: String) -> Suite`
