# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package tuple permits array

import iteratable
#
# Tuple<T> is the standard-library compatibility wrapper for tuple APIs.
# The VM also supports native immutable tuple values using `(a, b)` literals
# and the tuple() constructor. Native tuples use compact aggregate storage;
# this wrapper remains useful when an Iterator object is explicitly required.
# to_array() always returns a copy; no mutating operation is exposed.
#
private native sig __copy(items: Any[]) -> Any[] = "__vyron_builtin_array_copy"
private native sig __slice(items: Any[], start: Int, end: Int) -> Any[] = "__vyron_builtin_array_slice"

public class Tuple<T> implements iteratable.Iterator {
  internal var items: Any[] = []

  init(items: T[] = []) {
    this.items = __copy(items)
  }

  internal let pointer = 0

  override public sig next() -> T {
    let next = items[pointer]
    pointer += 1
    return next
  }

  override public sig hasNext() -> Bool = pointer < items.len()

  public sig length() -> Int { return this.items.length() }
  public sig len() -> Int { return this.items.length() }
  public sig size() -> Int { return this.items.length() }
  public sig is_empty() -> Bool { return this.items.length() == 0 }

  private sig normalize_index(index: Int) -> Int {
    var actual = index
    if (actual < 0) actual = this.items.length() + actual
    return actual
  }
  public sig get(index: Int) -> T { return this.items.get(this.normalize_index(index)) }
  public sig at(index: Int) -> T { return this.get(index) }
  public sig get_or(index: Int, fallback: T? = null) -> T? {
    var actual = this.normalize_index(index)
    if (actual < 0 || actual >= this.items.length()) return fallback
    return this.items[actual]
  }
  public sig first() -> T? {
    if (this.is_empty()) return null
    return this.items[0]
  }
  public sig last() -> T? {
    if (this.is_empty()) return null
    return this.items[this.items.length() - 1]
  }

  public sig contains(value: T) -> Bool { return this.index_of(value) >= 0 }
  public sig index_of(value: T, start: Int = 0) -> Int {
    var i = start
    if (i < 0) i = this.items.length() + i
    if (i < 0) i = 0
    while (i < this.items.length()) {
      if (this.items[i] == value) return i
      i = i + 1
    }
    return -1
  }
  public sig last_index_of(value: T) -> Int {
    var i = this.items.length() - 1
    while (i >= 0) {
      if (this.items[i] == value) return i
      i = i - 1
    }
    return -1
  }
  public sig count(value: T) -> Int {
    var total = 0
    var i = 0
    while (i < this.items.length()) {
      if (this.items[i] == value) total = total + 1
      i = i + 1
    }
    return total
  }

  public sig slice(start: Int, end: Int) -> Tuple<T> {
    return new Tuple<T>(__slice(this.items, start, end))
  }
  public sig concat(other: T[]) -> Tuple<T> {
    var result = __copy(this.items)
    var source = __copy(other)
    var i = 0
    while (i < source.length()) {
      result.add(source[i])
      i = i + 1
    }
    return new Tuple<T>(result)
  }

  public sig to_array() -> T[] { return __copy(this.items) }
  public sig to_list() -> T[] { return this.to_array() }
  public sig copy() -> Tuple<T> { return new Tuple<T>(this.items) }
  public sig concat_tuple(other: Tuple<T>) -> Tuple<T> {
    var result = __copy(this.items)
    var source = other.to_array()
    var i = 0
    while (i < source.length()) {
      result.add(source[i])
      i = i + 1
    }
    return new Tuple<T>(result)
  }

  public sig equals(other: Tuple<T>) -> Bool {
    if (this.length() != other.length()) return false
    var i = 0
    while (i < this.items.length()) {
      if (this.items[i] != other.get(i)) return false
      i = i + 1
    }
    return true
  }
}

# Construct native immutable tuple values.
public sig of(values: Any[] = []) -> Any {
  return tuple(values)
}

public sig empty() -> Any {
  return tuple()
}
