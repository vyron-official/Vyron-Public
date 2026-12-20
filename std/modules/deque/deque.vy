# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package deque

# Standalone double-ended queue. The two-stack implementation gives amortized
# O(1) operations at both ends while retaining VM-owned dynamic array storage.
#
private native sig __copy(items: Any[]) -> Any[] = "__vyron_builtin_array_copy"
private native sig __pop(items: Any[]) -> Any = "__vyron_builtin_array_pop"
private native sig __extend(items: Any[], other: Any[]) -> Void = "__vyron_builtin_array_extend"

public class Deque<T> {
  # left_items is stored in reverse logical order; right_items is forward.
  private var left_items: Any[] = []
  private var right_items: Any[] = []

  init(initial: T[] = []) { this.right_items = __copy(initial) }
  public sig size() -> Int { return this.left_items.length() + this.right_items.length() }
  public sig length() -> Int { return this.size() }
  public sig len() -> Int { return this.size() }
  public sig is_empty() -> Bool { return this.size() == 0 }
  public sig empty() -> Bool { return this.is_empty() }

  private sig move_right_to_left() -> Void {
    while (this.right_items.length() > 0) {
      this.left_items.add(__pop(this.right_items))
    }
  }
  private sig move_left_to_right() -> Void {
    while (this.left_items.length() > 0) {
      this.right_items.add(__pop(this.left_items))
    }
  }

  public sig push_front(value: T) -> Deque<T> {
    this.left_items.add(value)
    return this
  }
  public sig push_back(value: T) -> Deque<T> {
    this.right_items.add(value)
    return this
  }
  public sig offer_first(value: T) -> Bool {
    this.push_front(value)
    return true
  }
  public sig offer_last(value: T) -> Bool {
    this.push_back(value)
    return true
  }
  public sig add_front(value: T) -> Deque<T> { return this.push_front(value) }
  public sig add_back(value: T) -> Deque<T> { return this.push_back(value) }
  public sig add_first(value: T) -> Deque<T> { return this.push_front(value) }
  public sig add_last(value: T) -> Deque<T> { return this.push_back(value) }
  public sig offer(value: T) -> Bool {
    this.push_back(value)
    return true
  }

  public sig front() -> T? {
    if (this.is_empty()) return null
    if (this.left_items.length() > 0) {
      return this.left_items[this.left_items.length() - 1]
    }
    return this.right_items[0]
  }
  public sig back() -> T? {
    if (this.is_empty()) return null
    if (this.right_items.length() > 0) {
      return this.right_items[this.right_items.length() - 1]
    }
    return this.left_items[0]
  }
  public sig peek_front() -> T? { return this.front() }
  public sig peek_back() -> T? { return this.back() }
  public sig peek_first() -> T? { return this.front() }
  public sig peek_last() -> T? { return this.back() }

  public sig pop_front() -> T? {
    if (this.left_items.length() == 0) this.move_right_to_left()
    if (this.left_items.length() == 0) return null
    return __pop(this.left_items)
  }
  public sig pop_back() -> T? {
    if (this.right_items.length() == 0) this.move_left_to_right()
    if (this.right_items.length() == 0) return null
    return __pop(this.right_items)
  }
  public sig poll_first() -> T? { return this.pop_front() }
  public sig poll_last() -> T? { return this.pop_back() }
  public sig remove_first() -> T? { return this.pop_front() }
  public sig remove_last() -> T? { return this.pop_back() }

  public sig contains(value: T) -> Bool {
    var values = this.to_array()
    var i = 0
    while (i < values.length()) {
      if (values[i] == value) return true
      i = i + 1
    }
    return false
  }

  public sig remove(value: T) -> Bool {
    var values = this.to_array()
    var output: Any[] = []
    var removed = false
    var i = 0
    while (i < values.length()) {
      if (removed == false && values[i] == value) {
        removed = true
      } else {
        output.add(values[i])
      }
      i = i + 1
    }
    this.left_items = []
    this.right_items = output
    return removed
  }

  public sig clear() -> Void {
    this.left_items = []
    this.right_items = []
  }
  public sig to_array() -> T[] {
    var output: Any[] = []
    var i = this.left_items.length() - 1
    while (i >= 0) {
      output.add(this.left_items[i])
      i = i - 1
    }
    __extend(output, this.right_items)
    return output
  }
  public sig copy() -> Deque<T> { return new Deque<T>(this.to_array()) }
  public sig to_list() -> T[] { return this.to_array() }
}
