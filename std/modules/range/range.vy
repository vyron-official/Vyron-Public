# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package range

# range - lazy-ish integer ranges with functional helpers.
#
#   import range
#   let r = range.of(0, 10, 2)            # 0,2,4,6,8  (stop is exclusive)
#   println(r.to_array())
#   println(range.closed(1, 5).sum())     # 15 (inclusive)
#   println(range.of(1, 6).map((x) => x * x))
#   println(range.of(0, 100).contains(42))

public class Range {
  public var start: Int = 0
  public var stop: Int = 0
  public var step: Int = 1

  init(start: Int, stop: Int, step: Int = 1) {
    if step == 0 { throw new exception.RuntimeException("range: step cannot be 0") }
    this.start = start
    this.stop = stop
    this.step = step
  }

  public sig length() -> Int {
    if this.step > 0 {
      if this.stop <= this.start { return 0 }
      return (this.stop - this.start + this.step - 1) / this.step
    }
    if this.stop >= this.start { return 0 }
    return (this.start - this.stop - this.step - 1) / (0 - this.step)
  }

  public sig is_empty() -> Bool { return this.length() == 0 }

  public sig get(index: Int) -> Int {
    let n = this.length()
    var i = index
    if i < 0 { i = i + n }
    if i < 0 || i >= n { throw new exception.RuntimeException("range: index " + str(index) + " out of bounds") }
    return this.start + i * this.step
  }

  public sig contains(value: Int) -> Bool {
    if this.step > 0 {
      if value < this.start || value >= this.stop { return false }
    } else {
      if value > this.start || value <= this.stop { return false }
    }
    return (value - this.start) % this.step == 0
  }

  public sig to_array() {
    var out = []
    var v = this.start
    let n = this.length()
    var i = 0
    while i < n {
      out.add(v)
      v = v + this.step
      i = i + 1
    }
    return out
  }

  public sig reversed() -> Range {
    let n = this.length()
    if n == 0 { return new Range(0, 0, 1) }
    let last = this.start + (n - 1) * this.step
    var bound = this.start - 1
    if this.step < 0 { bound = this.start + 1 }
    return new Range(last, bound, 0 - this.step)
  }

  public sig each(action) {
    var v = this.start
    let n = this.length()
    var i = 0
    while i < n {
      action(v)
      v = v + this.step
      i = i + 1
    }
  }

  public sig map(transform) {
    var out = []
    var v = this.start
    let n = this.length()
    var i = 0
    while i < n {
      out.add(transform(v))
      v = v + this.step
      i = i + 1
    }
    return out
  }

  public sig filter(test) {
    var out = []
    var v = this.start
    let n = this.length()
    var i = 0
    while i < n {
      if test(v) { out.add(v) }
      v = v + this.step
      i = i + 1
    }
    return out
  }

  public sig reduce(combine, initial) {
    var acc = initial
    var v = this.start
    let n = this.length()
    var i = 0
    while i < n {
      acc = combine(acc, v)
      v = v + this.step
      i = i + 1
    }
    return acc
  }

  public sig sum() -> Int {
    let n = this.length()
    if n == 0 { return 0 }
    return n * (2 * this.start + (n - 1) * this.step) / 2
  }

  public sig describe() -> String {
    return "range(" + str(this.start) + ", " + str(this.stop) + ", " + str(this.step) + ")"
  }
}

import exception

# [start, stop) with optional step (negative steps count down).
public sig of(start: Int, stop: Int, step: Int = 1) -> Range {
  return new Range(start, stop, step)
}

# [start, stop] inclusive.
public sig closed(start: Int, stop: Int, step: Int = 1) -> Range {
  if step > 0 { return new Range(start, stop + 1, step) }
  return new Range(start, stop - 1, step)
}

public sig upto(count: Int) -> Range {
  return new Range(0, count, 1)
}
