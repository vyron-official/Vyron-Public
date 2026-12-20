# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package collections

#
# Higher-level collection types composed from Vyron's array primitive.
# Queue uses a head cursor with amortized compaction. Deque uses two stacks,
# making both-end pushes/pops amortized O(1) without another VM value type.
#
private native sig __copy(items: Any[]) -> Any[] = "__vyron_builtin_array_copy"
private native sig __insert(items: Any[], index: Int, value: Any) -> Void = "__vyron_builtin_array_insert"
private native sig __pop(items: Any[]) -> Any = "__vyron_builtin_array_pop"
private native sig __remove_at(items: Any[], index: Int) -> Any = "__vyron_builtin_array_remove_at"
private native sig __clear(items: Any[]) -> Void = "__vyron_builtin_array_clear"
private native sig __reverse(items: Any[]) -> Void = "__vyron_builtin_array_reverse"
private native sig __extend(items: Any[], other: Any[]) -> Void = "__vyron_builtin_array_extend"
private native sig __slice(items: Any[], start: Int, end: Int) -> Any[] = "__vyron_builtin_array_slice"
private native sig __sort(items: Any[], descending: Bool) -> Void = "__vyron_builtin_array_sort"

public class Collection<T> {
  private var items: Any[] = []

  init(initial: T[] = []) { this.items = __copy(initial) }
  public sig size() -> Int { return this.items.length() }
  public sig length() -> Int { return this.items.length() }
  public sig is_empty() -> Bool { return this.items.length() == 0 }
  public sig empty() -> Bool { return this.is_empty() }

  public sig add(value: T) -> Collection<T> {
    this.items.add(value)
    return this
  }
  public sig append(value: T) -> Collection<T> { return this.add(value) }
  public sig extend(values: T[]) -> Collection<T> {
    __extend(this.items, values)
    return this
  }
  public sig add_all(values: T[]) -> Collection<T> { return this.extend(values) }
  public sig get(index: Int) -> T { return this.items.get(index) }
  public sig at(index: Int) -> T { return this.items.get(index) }
  public sig set(index: Int, value: T) -> Collection<T> {
    this.items.set(index, value)
    return this
  }
  public sig insert(index: Int, value: T) -> Collection<T> {
    __insert(this.items, index, value)
    return this
  }
  public sig insert_all(index: Int, values: T[]) -> Collection<T> {
    var updated = __copy(this.items)
    var source = __copy(values)
    var i = 0
    while (i < source.length()) {
      __insert(updated, index + i, source[i])
      i = i + 1
    }
    this.items = updated
    return this
  }
  public sig remove_at(index: Int) -> T { return __remove_at(this.items, index) }
  public sig pop() -> T? { return __pop(this.items) }
  public sig first() -> T? {
    if (this.is_empty()) return null
    return this.items[0]
  }
  public sig last() -> T? {
    if (this.is_empty()) return null
    return this.items[this.items.length() - 1]
  }

  public sig contains(value: T) -> Bool { return this.index_of(value) >= 0 }
  public sig index_of(value: T) -> Int {
    var i = 0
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
  public sig remove(value: T) -> Bool {
    var index = this.index_of(value)
    if (index < 0) return false
    __remove_at(this.items, index)
    return true
  }
  public sig remove_last(value: T) -> Bool {
    var index = this.last_index_of(value)
    if (index < 0) return false
    __remove_at(this.items, index)
    return true
  }
  public sig remove_all(value: T) -> Int {
    # Stable compaction is O(n), even when many values match.
    var retained: Any[] = []
    var total = 0
    var i = 0
    while (i < this.items.length()) {
      if (this.items[i] == value) {
        total = total + 1
      } else {
        retained.add(this.items[i])
      }
      i = i + 1
    }
    this.items = retained
    return total
  }

  public sig clear() -> Void { __clear(this.items) }
  public sig reverse() -> Collection<T> {
    __reverse(this.items)
    return this
  }
  public sig sort(descending: Bool = false) -> Collection<T> {
    __sort(this.items, descending)
    return this
  }
  public sig slice(start: Int, end: Int) -> Collection<T> {
    return new Collection<T>(__slice(this.items, start, end))
  }
  public sig take(count: Int) -> Collection<T> {
    var end = count
    if (end < 0) end = 0
    if (end > this.size()) end = this.size()
    return new Collection<T>(__slice(this.items, 0, end))
  }
  public sig drop(count: Int) -> Collection<T> {
    var start = count
    if (start < 0) start = 0
    if (start > this.size()) start = this.size()
    return new Collection<T>(__slice(this.items, start, this.size()))
  }
  public sig reversed() -> Collection<T> {
    var output = this.copy()
    output.reverse()
    return output
  }
  public sig contains_all(values: T[]) -> Bool {
    var i = 0
    while (i < values.length()) {
      if (this.contains(values[i]) == false) return false
      i = i + 1
    }
    return true
  }
  public sig equals(other: Collection<T>) -> Bool {
    if (this.size() != other.size()) return false
    var i = 0
    while (i < this.size()) {
      if (this.items[i] != other.get(i)) return false
      i = i + 1
    }
    return true
  }
  public sig join(separator: String = "") -> String {
    var output = ""
    var i = 0
    while (i < this.size()) {
      if (i > 0) output = output + separator
      output = output + str(this.items[i])
      i = i + 1
    }
    return output
  }
  public sig copy() -> Collection<T> { return new Collection<T>(this.items) }
  public sig to_array() -> T[] { return __copy(this.items) }
}

public class Stack<T> {
  private var items: Any[] = []

  init(initial: T[] = []) { this.items = __copy(initial) }
  public sig size() -> Int { return this.items.length() }
  public sig length() -> Int { return this.items.length() }
  public sig is_empty() -> Bool { return this.items.length() == 0 }
  public sig empty() -> Bool { return this.is_empty() }
  public sig len() -> Int { return this.size() }

  public sig push(value: T) -> Stack<T> {
    this.items.add(value)
    return this
  }
  public sig add(value: T) -> Stack<T> { return this.push(value) }
  public sig offer(value: T) -> Bool {
    this.push(value)
    return true
  }
  public sig push_all(values: T[]) -> Stack<T> {
    __extend(this.items, values)
    return this
  }
  public sig add_all(values: T[]) -> Stack<T> { return this.push_all(values) }
  public sig peek() -> T? {
    if (this.is_empty()) return null
    return this.items[this.items.length() - 1]
  }
  public sig peek_or(fallback: T) -> T {
    if (this.is_empty()) return fallback
    return this.items[this.items.length() - 1]
  }
  public sig top() -> T? { return this.peek() }
  public sig pop() -> T? { return __pop(this.items) }
  public sig contains(value: T) -> Bool {
    var i = 0
    while (i < this.items.length()) {
      if (this.items[i] == value) return true
      i = i + 1
    }
    return false
  }
  public sig search(value: T) -> Int {
    var depth = 0
    var i = this.items.length() - 1
    while (i >= 0) {
      if (this.items[i] == value) return depth
      depth = depth + 1
      i = i - 1
    }
    return -1
  }
  public sig remove(value: T) -> Bool {
    var i = this.items.length() - 1
    while (i >= 0) {
      if (this.items[i] == value) {
        __remove_at(this.items, i)
        return true
      }
      i = i - 1
    }
    return false
  }
  public sig clear() -> Void { __clear(this.items) }
  public sig copy() -> Stack<T> { return new Stack<T>(this.items) }
  public sig to_array() -> T[] { return __copy(this.items) }
  public sig to_list() -> T[] { return this.to_array() }
}

public class Queue<T> {
  private var items: Any[] = []
  private var head: Int = 0

  init(initial: T[] = []) { this.items = __copy(initial) }
  public sig size() -> Int { return this.items.length() - this.head }
  public sig length() -> Int { return this.size() }
  public sig len() -> Int { return this.size() }
  public sig is_empty() -> Bool { return this.size() == 0 }
  public sig empty() -> Bool { return this.is_empty() }

  public sig enqueue(value: T) -> Queue<T> {
    this.items.add(value)
    return this
  }
  public sig push(value: T) -> Queue<T> { return this.enqueue(value) }
  public sig add(value: T) -> Queue<T> { return this.enqueue(value) }
  public sig offer(value: T) -> Bool {
    this.enqueue(value)
    return true
  }
  public sig enqueue_all(values: T[]) -> Queue<T> {
    __extend(this.items, values)
    return this
  }
  public sig add_all(values: T[]) -> Queue<T> { return this.enqueue_all(values) }
  public sig offer_all(values: T[]) -> Queue<T> { return this.enqueue_all(values) }

  public sig peek() -> T? {
    if (this.is_empty()) return null
    return this.items[this.head]
  }
  public sig front() -> T? { return this.peek() }

  public sig peek_or(fallback: T) -> T {
    if (this.is_empty()) return fallback
    return this.items[this.head]
  }

  public sig dequeue() -> T? {
    if (this.is_empty()) return null
    var value = this.items[this.head]
    this.head = this.head + 1

    if (this.head >= this.items.length()) {
      this.items = []
      this.head = 0
    } else if (this.head >= 32 && this.head * 2 >= this.items.length()) {
      var compacted: Any[] = []
      var i = this.head
      while (i < this.items.length()) {
        compacted.add(this.items[i])
        i = i + 1
      }
      this.items = compacted
      this.head = 0
    }
    return value
  }
  public sig remove() -> T? { return this.dequeue() }
  public sig poll() -> T? { return this.dequeue() }

  public sig contains(value: T) -> Bool {
    var i = this.head
    while (i < this.items.length()) {
      if (this.items[i] == value) return true
      i = i + 1
    }
    return false
  }

  public sig remove_value(value: T) -> Bool {
    var output: Any[] = []
    var removed = false
    var i = this.head
    while (i < this.items.length()) {
      if (removed == false && this.items[i] == value) {
        removed = true
      } else {
        output.add(this.items[i])
      }
      i = i + 1
    }
    this.items = output
    this.head = 0
    return removed
  }

  public sig clear() -> Void {
    this.items = []
    this.head = 0
  }
  public sig to_array() -> T[] {
    var output: Any[] = []
    var i = this.head
    while (i < this.items.length()) {
      output.add(this.items[i])
      i = i + 1
    }
    return output
  }
  public sig remove_all(values: T[]) -> Int {
    # Remove every occurrence matching any requested value in one pass.
    var source = __copy(values)
    var remaining: Any[] = []
    var removed = 0
    var i = this.head
    while (i < this.items.length()) {
      var matched = false
      var j = 0
      while (j < source.length()) {
        if (this.items[i] == source[j]) {
          matched = true
          break
        }
        j = j + 1
      }
      if (matched) removed = removed + 1
      else remaining.add(this.items[i])
      i = i + 1
    }
    this.items = remaining
    this.head = 0
    return removed
  }
  public sig copy() -> Queue<T> { return new Queue<T>(this.to_array()) }
  public sig to_list() -> T[] { return this.to_array() }
}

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

public class PriorityQueue<T> {
  private var items: Any[] = []
  private var min_first: Bool = true

  init(initial: T[] = [], min_first: Bool = true) {
    this.min_first = min_first
    var source = __copy(initial)
    var i = 0
    while (i < source.length()) {
      this.enqueue(source[i])
      i = i + 1
    }
  }

  public sig size() -> Int { return this.items.length() }
  public sig length() -> Int { return this.size() }
  public sig len() -> Int { return this.size() }
  public sig is_empty() -> Bool { return this.items.length() == 0 }
  public sig empty() -> Bool { return this.is_empty() }
  public sig min_first_order() -> Bool { return this.min_first }

  private sig comes_before(left: Any, right: Any, heap_min_first: Bool) -> Bool {
    if (heap_min_first) return left < right
    return left > right
  }

  private sig sift_up(heap: Any[], start_index: Int, heap_min_first: Bool) -> Void {
    var index = start_index
    while (index > 0) {
      var parent = (index - 1) / 2
      if (this.comes_before(heap[index], heap[parent], heap_min_first) == false) break
      var temporary = heap[parent]
      heap.set(parent, heap[index])
      heap.set(index, temporary)
      index = parent
    }
  }

  private sig sift_down(heap: Any[], start_index: Int, heap_min_first: Bool) -> Void {
    var index = start_index
    var length = heap.length()
    while (true) {
      var left = index * 2 + 1
      if (left >= length) break
      var best = left
      var right = left + 1
      if (right < length && this.comes_before(heap[right], heap[left], heap_min_first)) {
        best = right
      }
      if (this.comes_before(heap[best], heap[index], heap_min_first) == false) break
      var temporary = heap[index]
      heap.set(index, heap[best])
      heap.set(best, temporary)
      index = best
    }
  }

  private sig repair(heap: Any[], index: Int, heap_min_first: Bool) -> Void {
    if (index < 0 || index >= heap.length()) {
      return
    }
    if (index > 0) {
      var parent = (index - 1) / 2
      if (this.comes_before(heap[index], heap[parent], heap_min_first)) {
        this.sift_up(heap, index, heap_min_first)
        return
      }
    }
    this.sift_down(heap, index, heap_min_first)
  }

  public sig enqueue(value: T) -> PriorityQueue<T> {
    #
    # Validate comparability against the root before mutation. A valid heap is
    # homogeneous in its comparison domain (Int/Float may mix; enums must be
    # from one declaration), so this catches incompatible insertions before
    # changing state. Normal insertion is then O(log n), not O(n) via a copy.
    #
    if (this.is_empty() == false) {
      this.comes_before(value, this.items[0], this.min_first)
    }
    this.items.add(value)
    this.sift_up(this.items, this.items.length() - 1, this.min_first)
    return this
  }
  public sig push(value: T) -> PriorityQueue<T> { return this.enqueue(value) }
  public sig add(value: T) -> PriorityQueue<T> { return this.enqueue(value) }
  public sig offer(value: T) -> Bool {
    this.enqueue(value)
    return true
  }

  public sig peek() -> T? {
    if (this.is_empty()) return null
    return this.items[0]
  }
  public sig peek_or(fallback: T) -> T {
    if (this.is_empty()) return fallback
    return this.items[0]
  }

  public sig dequeue() -> T? {
    if (this.is_empty()) return null
    var result = this.items[0]
    var last = __pop(this.items)
    if (this.items.length() > 0) {
      this.items.set(0, last)
      this.sift_down(this.items, 0, this.min_first)
    }
    return result
  }
  public sig pop() -> T? { return this.dequeue() }
  public sig poll() -> T? { return this.dequeue() }

  public sig contains(value: T) -> Bool {
    var i = 0
    while (i < this.items.length()) {
      if (this.items[i] == value) return true
      i = i + 1
    }
    return false
  }
  public sig index_of(value: T) -> Int {
    var i = 0
    while (i < this.items.length()) {
      if (this.items[i] == value) return i
      i = i + 1
    }
    return -1
  }
  public sig remove(value: T) -> Bool {
    var index = this.index_of(value)
    if (index < 0) return false
    var last = __pop(this.items)
    if (index < this.items.length()) {
      this.items.set(index, last)
      this.repair(this.items, index, this.min_first)
    }
    return true
  }
  public sig clear() -> Void { __clear(this.items) }
  public sig to_array() -> T[] { return __copy(this.items) }
  public sig sorted_values() -> T[] {
    # Native sort is O(n log n); draining a copied heap added avoidable overhead.
    var output = __copy(this.items)
    __sort(output, this.min_first == false)
    return output
  }
  public sig copy() -> PriorityQueue<T> { return new PriorityQueue<T>(this.items, this.min_first) }
  public sig to_list() -> T[] { return this.to_array() }
}
