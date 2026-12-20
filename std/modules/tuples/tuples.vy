# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package tuples

#
# TupleView<T> is a fixed-length, homogeneous, read-only-by-API sequence.
# Use Tuple<Any> for a heterogeneous dynamic tuple. The VM currently has no
# separate TUPLE ValueType, so private storage is a copied primitive array.
# to_array() always returns a copy; no mutating operation is exposed.
#
private native sig __copy(items: Any[]) -> Any[] = "__vyron_builtin_array_copy"
private native sig __slice(items: Any[], start: Int, end: Int) -> Any[] = "__vyron_builtin_array_slice"

public class TupleView<T> {
  private var items: Any[] = []

  init(items: T[] = []) {
    this.items = __copy(items)
  }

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

  public sig slice(start: Int, end: Int) -> TupleView<T> {
    return new TupleView<T>(__slice(this.items, start, end))
  }
  public sig concat(other: T[]) -> TupleView<T> {
    var result = __copy(this.items)
    var source = __copy(other)
    var i = 0
    while (i < source.length()) {
      result.add(source[i])
      i = i + 1
    }
    return new TupleView<T>(result)
  }

  public sig to_array() -> T[] { return __copy(this.items) }
  public sig to_list() -> T[] { return this.to_array() }
  public sig copy() -> TupleView<T> { return new TupleView<T>(this.items) }
  public sig concat_tuple(other: TupleView<T>) -> TupleView<T> {
    var result = __copy(this.items)
    var source = other.to_array()
    var i = 0
    while (i < source.length()) {
      result.add(source[i])
      i = i + 1
    }
    return new TupleView<T>(result)
  }

  public sig equals(other: TupleView<T>) -> Bool {
    if (this.length() != other.length()) return false
    var i = 0
    while (i < this.items.length()) {
      if (this.items[i] != other.get(i)) return false
      i = i + 1
    }
    return true
  }
}

# Compatibility alias; the native tuple primitive is distinct from this view.
public typealias Tuple<T> = TupleView<T>
