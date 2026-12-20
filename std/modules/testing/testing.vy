# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package testing

# Lightweight assertion and test-suite primitives for scripts and packages.

import exception

public class TestSuite {
  private var suite_name: String = "tests"
  private var passed_count: Int = 0
  private var failed_count: Int = 0
  private var failure_messages: String[] = []

  init(name: String = "tests") { this.suite_name = name }

  public sig name() -> String { return this.suite_name }
  public sig passed() -> Int { return this.passed_count }
  public sig failed() -> Int { return this.failed_count }
  public sig total() -> Int { return this.passed_count + this.failed_count }
  public sig failures() -> String[] { return this.failure_messages }

  public sig check(condition: Bool, message: String = "assertion failed") -> Bool {
    if condition {
      this.passed_count = this.passed_count + 1
      return true
    }
    this.failed_count = this.failed_count + 1
    this.failure_messages.add(message)
    return false
  }

  public sig equal<T>(actual: T, expected: T, message: String = "values are not equal") -> Bool {
    return this.check(actual == expected, message + "; expected=" + str(expected) + ", actual=" + str(actual))
  }

  public sig not_equal<T>(actual: T, expected: T, message: String = "values unexpectedly equal") -> Bool {
    return this.check(actual != expected, message)
  }

  public sig is_true(actual: Bool, message: String = "expected true") -> Bool {
    return this.check(actual, message)
  }

  public sig is_false(actual: Bool, message: String = "expected false") -> Bool {
    return this.check(actual == false, message)
  }

  public sig is_null(actual: Any, message: String = "expected null") -> Bool {
    return this.check(actual == null, message)
  }

  public sig not_null(actual: Any, message: String = "expected a non-null value") -> Bool {
    return this.check(actual != null, message)
  }

  public sig assert_all() -> Void {
    if this.failed_count > 0 {
      throw new exception.RuntimeException(this.summary())
    }
  }

  public sig summary() -> String {
    return this.suite_name + ": " + str(this.passed_count) + " passed, " +
           str(this.failed_count) + " failed, " + str(this.total()) + " total"
  }

  public sig report() -> Bool {
    println(this.summary())
    for message in this.failure_messages { println("  FAIL: " + message) }
    return this.failed_count == 0
  }
}

public sig assert_equal<T>(actual: T, expected: T, message: String = "values are not equal") -> Void {
  if actual != expected {
    throw new exception.RuntimeException(message + "; expected=" + str(expected) + ", actual=" + str(actual))
  }
}

public sig assert_true(actual: Bool, message: String = "expected true") -> Void {
  if actual == false { throw new exception.RuntimeException(message) }
}

public sig assert_false(actual: Bool, message: String = "expected false") -> Void {
  if actual { throw new exception.RuntimeException(message) }
}
