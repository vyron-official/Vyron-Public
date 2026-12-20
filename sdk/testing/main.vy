package testing

import exception

# Named test cases. Call done() last: it throws if any case failed.
public class Suite {
  private var name: String = "tests"
  private var passed: Int = 0
  private var failures: String[] = []

  init(name: String = "tests") { this.name = name }

  public sig test(label: String, body) -> Void {
    try {
      body()
      this.passed = this.passed + 1
    } catch e {
      this.failures.add(label + ": " + e.message)
    }
  }

  public sig failed() -> Int { return len(this.failures) }

  public sig done() -> Void {
    for f in this.failures { println("  FAIL " + f) }
    println(this.name + ": " + str(this.passed) + " passed, " + str(len(this.failures)) + " failed")
    if len(this.failures) > 0 { throw new exception.RuntimeException(this.name + " failed") }
  }
}

public sig eq(actual: Any, expected: Any) -> Void {
  if actual != expected {
    throw new exception.RuntimeException("expected " + str(expected) + ", got " + str(actual))
  }
}

public sig ok(condition: Bool, message: String = "condition is false") -> Void {
  if !condition { throw new exception.RuntimeException(message) }
}

public sig raises(body) -> Void {
  var raised = false
  try { body() } catch e { raised = true }
  if !raised { throw new exception.RuntimeException("expected an exception") }
}

# Property check over `runs` pseudo-random Ints in [lo, hi]; reproducible by seed.
public sig for_all(runs: Int, lo: Int, hi: Int, property, seed: Int = 12345) -> Void {
  if hi < lo { throw new exception.RuntimeException("for_all: hi < lo") }
  var state = seed % 2147483647
  if state <= 0 { state = state + 2147483646 }
  var i = 0
  while i < runs {
    state = (state * 48271) % 2147483647
    let x = lo + state % (hi - lo + 1)
    if !property(x) {
      throw new exception.RuntimeException("property failed for " + str(x) + " (seed " + str(seed) + ")")
    }
    i = i + 1
  }
}
