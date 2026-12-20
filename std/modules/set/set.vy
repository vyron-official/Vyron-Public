# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package set

#
# High-level Set<T> API backed by Vyron's native insertion-ordered Set value.
# Membership and removal use the VM's hash index; operations preserve insertion
# order while duplicate insertion is rejected.

public class Set<T> {
  private var items: Any

  init(initial: T[] = []) {
    this.items = set(initial)
  }

  public sig size() -> Int { return this.items.length() }
  public sig length() -> Int { return this.items.length() }
  public sig len() -> Int { return this.items.length() }
  public sig is_empty() -> Bool { return this.items.length() == 0 }
  public sig empty() -> Bool { return this.is_empty() }

  public sig contains(value: T) -> Bool {
    return this.items.contains(value)
  }
  public sig has(value: T) -> Bool { return this.contains(value) }

  public sig add(value: T) -> Bool {
    if this.items.contains(value) { return false }
    this.items.add(value)
    return true
  }

  public sig update(other: Set<T>) -> Set<T> {
    var source = other.values()
    var i = 0
    while (i < source.length()) {
      this.add(source[i])
      i = i + 1
    }
    return this
  }

  public sig add_all(values: T[]) -> Set<T> {
    var source = values
    var i = 0
    while (i < source.length()) {
      this.add(source[i])
      i = i + 1
    }
    return this
  }

  public sig remove(value: T) -> Bool {
    return this.items.remove(value)
  }
  public sig discard(value: T) -> Void { this.items.discard(value) }

  public sig pop() -> T? {
    if (this.is_empty()) return null
    var current = this.items.to_array()
    let value = current[current.length() - 1]
    this.items.remove(value)
    return value
  }

  public sig remove_all(values: T[]) -> Set<T> {
    # Compact once so deleting many values does not repeatedly shift the tail.
    var source = values
    var retained: Any[] = []
    var i = 0
    var current = this.items.to_array()
    while (i < current.length()) {
      var should_remove = false
      var j = 0
      while (j < source.length()) {
        if (current[i] == source[j]) {
          should_remove = true
          break
        }
        j = j + 1
      }
      if (should_remove == false) retained.add(current[i])
      i = i + 1
    }
    this.items = set(retained)
    return this
  }

  public sig clear() -> Void { this.items.clear() }

  public sig values() -> T[] { return this.items.to_array() }
  public sig to_array() -> T[] { return this.values() }
  public sig copy() -> Set<T> { return new Set<T>(this.values()) }

  public sig union(other: Set<T>) -> Set<T> {
    var output = this.copy()
    output.update(other)
    return output
  }

  public sig intersection(other: Set<T>) -> Set<T> {
    var output = new Set<T>()
    var i = 0
    while (i < this.items.length()) {
      if (other.contains(this.items[i])) output.add(this.items[i])
      i = i + 1
    }
    return output
  }

  public sig difference(other: Set<T>) -> Set<T> {
    var output = new Set<T>()
    var i = 0
    while (i < this.items.length()) {
      if (other.contains(this.items[i]) == false) output.add(this.items[i])
      i = i + 1
    }
    return output
  }

  public sig symmetric_difference(other: Set<T>) -> Set<T> {
    var output = new Set<T>()
    var i = 0
    while (i < this.items.length()) {
      if (other.contains(this.items[i]) == false) output.add(this.items[i])
      i = i + 1
    }
    var right = other.values()
    i = 0
    while (i < right.length()) {
      if (this.contains(right[i]) == false) output.add(right[i])
      i = i + 1
    }
    return output
  }

  public sig retain_all(other: Set<T>) -> Set<T> {
    return this.intersection_update(other)
  }
  public sig intersection_with(other: Set<T>) -> Set<T> { return this.intersection(other) }
  public sig difference_with(other: Set<T>) -> Set<T> { return this.difference(other) }

  public sig intersection_update(other: Set<T>) -> Set<T> {
    var output = this.intersection(other)
    this.items = set(output.values())
    return this
  }

  public sig difference_update(other: Set<T>) -> Set<T> {
    var output = this.difference(other)
    this.items = set(output.values())
    return this
  }

  public sig symmetric_difference_update(other: Set<T>) -> Set<T> {
    var output = this.symmetric_difference(other)
    this.items = set(output.values())
    return this
  }

  public sig contains_all(other: Set<T>) -> Bool {
    var right = other.values()
    var i = 0
    while (i < right.length()) {
      if (this.contains(right[i]) == false) return false
      i = i + 1
    }
    return true
  }
  public sig contains_all_values(values: T[]) -> Bool {
    var i = 0
    while (i < values.length()) {
      if (this.contains(values[i]) == false) return false
      i = i + 1
    }
    return true
  }
  public sig is_subset_of(other: Set<T>) -> Bool { return other.contains_all(this) }
  public sig is_subset(other: Set<T>) -> Bool { return this.is_subset_of(other) }
  public sig is_superset_of(other: Set<T>) -> Bool { return this.contains_all(other) }
  public sig is_superset(other: Set<T>) -> Bool { return this.is_superset_of(other) }
  public sig is_disjoint(other: Set<T>) -> Bool { return this.intersection(other).is_empty() }
  public sig to_list() -> T[] { return this.values() }

  public sig equals(other: Set<T>) -> Bool {
    return this.size() == other.size() && this.is_subset_of(other)
  }
}
