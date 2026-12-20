# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package unittest

# unittest - tiny test runner with assertions.
#
#   import unittest
#   var suite = unittest.suite("math")
#   suite.test("adds", () => unittest.equal(1 + 1, 2))
#   suite.test("fails", () => unittest.equal(1, 2, "one is not two"))
#   suite.test("throws", () => unittest.raises(() => int("x")))
#   let ok = suite.run()                  # prints a report, returns true if all passed
#
# Assertions throw on failure: equal, not_equal, truthy, falsy, is_null,
# close (floats), contains, raises.

import exception

public sig fail(message: String) {
  throw new exception.RuntimeException(message)
}

public sig equal(actual, expected, message: String = "") {
  if actual != expected {
    var m = "expected " + str(expected) + " but got " + str(actual)
    if message != "" { m = message + ": " + m }
    fail(m)
  }
}

public sig not_equal(actual, other, message: String = "") {
  if actual == other { fail(message + " values are equal: " + str(actual)) }
}

public sig truthy(value, message: String = "expected a true value") {
  if !value { fail(message) }
}

public sig falsy(value, message: String = "expected a false value") {
  if value { fail(message) }
}

public sig is_null(value, message: String = "expected null") {
  if value != null { fail(message + ", got " + str(value)) }
}

public sig close(actual: Float, expected: Float, tolerance: Float = 0.000001) {
  var d = actual - expected
  if d < 0.0 { d = 0.0 - d }
  if d > tolerance { fail("expected " + str(expected) + " +/- " + str(tolerance) + " but got " + str(actual)) }
}

public sig contains(container, item) {
  if !container.contains(item) { fail(str(container) + " does not contain " + str(item)) }
}

# Passes only if `action()` throws.
public sig raises(action) {
  var threw = false
  try {
    action()
  } catch _ {
    threw = true
  }
  if !threw { fail("expected an exception, none was thrown") }
}

public class Suite {
  public var name: String = ""
  public var names = []
  public var bodies = []

  init(name: String) {
    this.name = name
  }

  public sig test(name: String, body) {
    this.names.add(name)
    this.bodies.add(body)
  }

  public sig run() -> Bool {
    var passed = 0
    var failed = 0
    println("== " + this.name + " ==")
    var i = 0
    while i < len(this.names) {
      try {
        this.bodies[i]()
        println("  ok    " + this.names[i])
        passed = passed + 1
      } catch e {
        var reason = str(e)
        if type_name(e) != "string" { reason = e.message }
        println("  FAIL  " + this.names[i] + " -> " + reason)
        failed = failed + 1
      }
      i = i + 1
    }
    println(str(passed) + " passed, " + str(failed) + " failed")
    return failed == 0
  }
}

public sig suite(name: String) -> Suite {
  return new Suite(name)
}
