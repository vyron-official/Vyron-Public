# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package array permits tuple
#
# Array<T> is Vyron's object-oriented interface over the VM's native mutable
# array value. Native targets are intentionally limited to primitive storage
# operations; searching, slicing policy, and collection algorithms stay here.
#
private native sig __copy(items: Any[]) -> Any[] = "__vyron_builtin_array_copy"
private native sig __insert(items: Any[], index: Int, value: Any) -> Void = "__vyron_builtin_array_insert"
private native sig __remove_at(items: Any[], index: Int) -> Any = "__vyron_builtin_array_remove_at"
private native sig __clear(items: Any[]) -> Void = "__vyron_builtin_array_clear"
private native sig __reverse(items: Any[]) -> Void = "__vyron_builtin_array_reverse"
private native sig __extend(items: Any[], other: Any[]) -> Void = "__vyron_builtin_array_extend"
private native sig __slice(items: Any[], start: Int, end: Int) -> Any[] = "__vyron_builtin_array_slice"
private native sig __sort(items: Any[], descending: Bool) -> Void = "__vyron_builtin_array_sort"
private native sig __add(items: Any[], value: Any) -> Void = "__vyron_builtin_array_add"
private native sig __set(items: Any[], index: Int, value: Any) -> Void = "__vyron_builtin_array_set"

public class Array<T> {
  internal var items: Any[] = []

  init(items: T[] = []) {
    this.items = __copy(items)
  }

  # Normalize element indexes. Invalid indexes remain invalid so the VM emits
  # its standard bounds diagnostic instead of silently selecting an element.
  private sig normalize_element_index(index: Int) -> Int {
    var actual = index
    if (actual < 0) actual = this.length() + actual
    return actual
  }

  # Rebinding `this.items` would only change a transient wrapper, not the array
  # the caller holds. Always mutate the shared storage in place instead.
  private sig __replace_contents(replacement: Any[]) -> Void {
    __clear(this.items)
    __extend(this.items, replacement)
  }

  # Array-style insertion clamps negative/oversized boundaries.
  private sig normalize_insert_index(index: Int) -> Int {
    var actual = index
    var length = this.length()
    if (actual < 0) actual = length + actual
    if (actual < 0) actual = 0
    if (actual > length) actual = length
    return actual
  }

  # Size and element access.
  public sig length() -> Int { return len(this.items) }
  public sig size() -> Int { return this.length() }
  public sig is_empty() -> Bool { return this.length() == 0 }
  public sig empty() -> Bool { return this.is_empty() }

  public sig get(index: Int) -> T { return this.items[this.normalize_element_index(index)] }
  public sig at(index: Int) -> T { return this.get(index) }
  public sig get_or(index: Int, fallback: T? = null) -> T? {
    var actual = index
    var length = this.length()
    if (actual < 0) actual = length + actual
    if (actual < 0 || actual >= length) return fallback
    return this.items[actual]
  }
  public sig has_index(index: Int) -> Bool {
    var actual = index
    var length = this.length()
    if (actual < 0) actual = length + actual
    return actual >= 0 && actual < length
  }
  public sig swap(left_index: Int, right_index: Int) -> Array<T> {
    var left = this.normalize_element_index(left_index)
    var right = this.normalize_element_index(right_index)
    var left_value = this.items[left]
    var right_value = this.items[right]
    __set(this.items, left, right_value)
    __set(this.items, right, left_value)
    return this
  }
  public sig set(index: Int, value: T) -> Array<T> {
    __set(this.items, this.normalize_element_index(index), value)
    return this
  }

  public sig first() -> T? {
    if (this.is_empty()) return null
    return this.items[0]
  }
  public sig last() -> T? {
    if (this.is_empty()) return null
    return this.items[this.length() - 1]
  }

  # Growth and removal.
  public sig add(value: T) -> Array<T> {
    __add(this.items, value)
    return this
  }
  public sig append(value: T) -> Array<T> { return this.add(value) }
  public sig push(value: T) -> Array<T> { return this.add(value) }

  public sig extend(other: T[]) -> Array<T> {
    __extend(this.items, other)
    return this
  }
  public sig extend_array(other: Array<T>) -> Array<T> {
    __extend(this.items, other.to_array())
    return this
  }

  public sig insert(index: Int, value: T) -> Array<T> {
    __insert(this.items, this.normalize_insert_index(index), value)
    return this
  }

  public sig insert_all(index: Int, values: T[]) -> Array<T> {
    # Build off to the side so a type/bounds error cannot leave half an insert.
    var updated = __copy(this.items)
    var source = __copy(values)
    var insert_at = this.normalize_insert_index(index)
    var i = 0
    while (i < source.length()) {
      __insert(updated, insert_at + i, source[i])
      i = i + 1
    }
    this.__replace_contents(updated)
    return this
  }

  public sig pop(index: Int = -1) -> T? {
    if (this.is_empty()) return null
    return __remove_at(this.items, this.normalize_element_index(index))
  }
  public sig pop_at(index: Int) -> T { return this.remove_at(index) }
  public sig remove_at(index: Int) -> T {
    return __remove_at(this.items, this.normalize_element_index(index))
  }
  public sig delete_at(index: Int) -> T { return this.remove_at(index) }
  public sig delete(index: Int) -> T { return this.remove_at(index) }

  public sig shift() -> T? { return this.pop(0) }

  public sig unshift(value: T) -> Int {
    __insert(this.items, 0, value)
    return this.length()
  }

  public sig remove(value: T) -> Bool {
    var index = this.index_of(value)
    if (index < 0) return false
    __remove_at(this.items, index)
    return true
  }
  public sig remove_value(value: T) -> Bool { return this.remove(value) }
  public sig remove_first(value: T) -> Bool { return this.remove(value) }
  public sig remove_last(value: T) -> Bool {
    var index = this.last_index_of(value)
    if (index < 0) return false
    __remove_at(this.items, index)
    return true
  }

  public sig remove_all(value: T) -> Int {
    # Compact in one pass rather than shifting the tail for every match.
    var retained: Any[] = []
    var removed = 0
    var index = 0
    while (index < this.length()) {
      if (this.items[index] == value) {
        removed = removed + 1
      } else {
        __add(retained, this.items[index])
      }
      index = index + 1
    }
    this.__replace_contents(retained)
    return removed
  }

  public sig clear() -> Void { __clear(this.items) }

  # Search uses Vyron's == semantics; it does not imply deep structural equality.
  public sig contains(value: T) -> Bool {
    return this.index_of(value) >= 0
  }
  public sig includes(value: T) -> Bool { return this.contains(value) }

  public sig index(value: T) -> Int { return this.index_of(value) }
  public sig find_index(value: T) -> Int { return this.index_of(value) }

  public sig index_of(value: T) -> Int {
    var i = 0
    while (i < this.length()) {
      if (this.items[i] == value) return i
      i = i + 1
    }
    return -1
  }

  public sig last_index_of(value: T) -> Int {
    var i = this.length() - 1
    while (i >= 0) {
      if (this.items[i] == value) return i
      i = i - 1
    }
    return -1
  }

  public sig count(value: T) -> Int {
    var result = 0
    var i = 0
    while (i < this.length()) {
      if (this.items[i] == value) result = result + 1
      i = i + 1
    }
    return result
  }

  public sig contains_all(values: T[]) -> Bool {
    var i = 0
    while (i < values.length()) {
      if (this.contains(values[i]) == false) return false
      i = i + 1
    }
    return true
  }

  # Copying and sequence transformations. All returned arrays are independent.
  public sig copy() -> Array<T> { return new Array<T>(this.items) }
  public sig to_list() -> T[] { return this.to_array() }
  public sig as_array() -> T[] { return this.to_array() }
  public sig take(count: Int) -> Array<T> {
    var end = count
    if (end < 0) end = 0
    if (end > this.length()) end = this.length()
    return this.slice(0, end)
  }
  public sig take_last(count: Int) -> Array<T> {
    var start = this.length() - count
    if (count < 0) start = this.length()
    if (start < 0) start = 0
    return this.slice(start, this.length())
  }
  public sig drop(count: Int) -> Array<T> {
    var start = count
    if (start < 0) start = 0
    if (start > this.length()) start = this.length()
    return this.slice(start, this.length())
  }
  public sig drop_last(count: Int) -> Array<T> {
    var end = this.length() - count
    if (count < 0) end = this.length()
    if (end < 0) end = 0
    return this.slice(0, end)
  }
  public sig compact() -> Array<T> {
    var output: Any[] = []
    var i = 0
    while (i < this.length()) {
      if (this.items[i] != null) __add(output, this.items[i])
      i = i + 1
    }
    return new Array<T>(output)
  }
  public sig binary_search(value: T) -> Int {
    var low = 0
    var high = this.length() - 1
    while (low <= high) {
      var middle = low + ((high - low) / 2)
      var candidate = this.items[middle]
      if (candidate == value) {
        return middle
      }
      if (candidate < value) {
        low = middle + 1
      } else {
        high = middle - 1
      }
    }
    return -low - 1
  }
  public sig to_array() -> T[] { return __copy(this.items) }
  public sig slice(start: Int, end: Int) -> Array<T> {
    return new Array<T>(__slice(this.items, start, end))
  }
  public sig concat(other: T[]) -> Array<T> {
    var output = this.copy()
    output.extend(other)
    return output
  }
  public sig reversed() -> Array<T> {
    var output = this.copy()
    output.reverse()
    return output
  }
  public sig reverse() -> Array<T> {
    __reverse(this.items)
    return this
  }
  # sort() ascending, sort(true) descending, or sort((a, b) => a - b) with a comparator.
  public sig sort(order: Any = false) -> Array<T> {
    if (order == true || order == false) {
      __sort(this.items, order)
      return this
    }
    return this.sort_with(order)
  }
  public sig sorted(order: Any = false) -> Array<T> {
    var output = this.copy()
    output.sort(order)
    return output
  }

  public sig splice(start: Int, delete_count: Int) -> T[] {
    # Remove a contiguous range in linear time, returning the removed values.
    var length = this.length()
    var actual_start = start
    if (actual_start < 0) actual_start = length + actual_start
    if (actual_start < 0) actual_start = 0
    if (actual_start > length) actual_start = length

    var remaining = delete_count
    if (remaining < 0) remaining = 0
    var available = length - actual_start
    if (remaining > available) remaining = available
    var actual_end = actual_start + remaining
    var removed = __slice(this.items, actual_start, actual_end)
    var updated = __slice(this.items, 0, actual_start)
    __extend(updated, __slice(this.items, actual_end, length))
    this.__replace_contents(updated)
    return removed
  }

  public sig fill(value: T) -> Array<T> {
    var i = 0
    while (i < this.length()) {
      __set(this.items, i, value)
      i = i + 1
    }
    return this
  }

  public sig fill_range(value: T, start: Int, end: Int) -> Array<T> {
    var length = this.length()
    var lower = start
    var upper = end
    if (lower < 0) {
      if (lower < -length) lower = 0
      else lower = length + lower
    }
    if (upper < 0) {
      if (upper < -length) upper = 0
      else upper = length + upper
    }
    if (lower < 0) lower = 0
    if (upper < 0) upper = 0
    if (lower > length) lower = length
    if (upper > length) upper = length
    var i = lower
    while (i < upper) {
      __set(this.items, i, value)
      i = i + 1
    }
    return this
  }

  public sig chunk(chunk_size: Int) -> T[][] {
    var output: T[][] = []
    if (chunk_size <= 0) return output
    var start = 0
    while (start < this.length()) {
      var end = start + chunk_size
      if (end > this.length()) end = this.length()
      __add(output, cast(__slice(this.items, start, end), "Array<T>"))
      start = end
    }
    return output
  }

  public sig rotate(distance: Int) -> Array<T> {
    var length = this.length()
    if (length == 0) return this
    var shift = distance % length
    if (shift < 0) shift = shift + length
    if (shift == 0) return this
    var rotated = __slice(this.items, length - shift, length)
    __extend(rotated, __slice(this.items, 0, length - shift))
    this.__replace_contents(rotated)
    return this
  }

  public sig min() -> T? {
    if (this.is_empty()) return null
    var best = this.items[0]
    var i = 1
    while (i < this.length()) {
      if (this.items[i] < best) best = this.items[i]
      i = i + 1
    }
    return best
  }

  public sig max() -> T? {
    if (this.is_empty()) return null
    var best = this.items[0]
    var i = 1
    while (i < this.length()) {
      if (this.items[i] > best) best = this.items[i]
      i = i + 1
    }
    return best
  }

  public sig remove_duplicates() -> Array<T> { return this.unique() }

  public sig unique() -> Array<T> {
    var output: Any[] = []
    var i = 0
    while (i < this.length()) {
      var found = false
      var j = 0
      while (j < output.length()) {
        if (output[j] == this.items[i]) {
          found = true
          break
        }
        j = j + 1
      }
      if (found == false) __add(output, this.items[i])
      i = i + 1
    }
    return new Array<T>(output)
  }

  public sig equals(other: Array<T>) -> Bool {
    if (this.length() != other.length()) return false
    var i = 0
    while (i < this.length()) {
      if (this.items[i] != other.get(i)) return false
      i = i + 1
    }
    return true
  }

  # ---- Higher-order helpers (work with lambdas and named functions) ----
  public sig map(f: Any) -> Any[] {
    var out: Any[] = []
    var i = 0
    var n = this.length()
    while (i < n) {
      __add(out, f(this.items[i]))
      i = i + 1
    }
    return out
  }
  public sig filter(f: Any) -> T[] {
    var out: Any[] = []
    var i = 0
    var n = this.length()
    while (i < n) {
      var item = this.items[i]
      if (f(item)) __add(out, item)
      i = i + 1
    }
    return out
  }
  public sig reduce(f: Any, initial: Any) -> Any {
    var acc = initial
    var i = 0
    var n = this.length()
    while (i < n) {
      acc = f(acc, this.items[i])
      i = i + 1
    }
    return acc
  }
  public sig each(f: Any) -> Void {
    var i = 0
    var n = this.length()
    while (i < n) {
      f(this.items[i])
      i = i + 1
    }
  }
  public sig for_each(f: Any) -> Void { this.each(f) }
  public sig any(f: Any) -> Bool {
    var i = 0
    var n = this.length()
    while (i < n) {
      if (f(this.items[i])) return true
      i = i + 1
    }
    return false
  }
  public sig all(f: Any) -> Bool {
    var i = 0
    var n = this.length()
    while (i < n) {
      if (!f(this.items[i])) return false
      i = i + 1
    }
    return true
  }
  public sig count_if(f: Any) -> Int {
    var total = 0
    var i = 0
    var n = this.length()
    while (i < n) {
      if (f(this.items[i])) total = total + 1
      i = i + 1
    }
    return total
  }
  public sig find(f: Any) -> T? {
    var i = 0
    var n = this.length()
    while (i < n) {
      var item = this.items[i]
      if (f(item)) return item
      i = i + 1
    }
    return null
  }
  public sig flat_map(f: Any) -> Any[] {
    var out: Any[] = []
    var i = 0
    var n = this.length()
    while (i < n) {
      var part = f(this.items[i])
      var j = 0
      var m = len(part)
      while (j < m) {
        __add(out, part[j])
        j = j + 1
      }
      i = i + 1
    }
    return out
  }
  public sig sum() -> Any {
    var acc = 0
    var i = 0
    var n = this.length()
    while (i < n) {
      acc = acc + this.items[i]
      i = i + 1
    }
    return acc
  }
  # Stable merge sort driven by a comparator `cmp(a, b)` (negative, zero, positive).
  public sig sort_with(cmp: Any) -> Array<T> {
    var n = this.length()
    if (n < 2) return this
    var src: Any[] = __copy(this.items)
    var dst: Any[] = __copy(this.items)
    var width = 1
    while (width < n) {
      var lo = 0
      while (lo < n) {
        var mid = lo + width
        if (mid > n) mid = n
        var hi = lo + 2 * width
        if (hi > n) hi = n
        var a = lo
        var b = mid
        var k = lo
        while (a < mid && b < hi) {
          if (cmp(src[b], src[a]) < 0) {
            dst[k] = src[b]
            b = b + 1
          } else {
            dst[k] = src[a]
            a = a + 1
          }
          k = k + 1
        }
        while (a < mid) {
          dst[k] = src[a]
          a = a + 1
          k = k + 1
        }
        while (b < hi) {
          dst[k] = src[b]
          b = b + 1
          k = k + 1
        }
        lo = lo + 2 * width
      }
      var swap = src
      src = dst
      dst = swap
      width = width * 2
    }
    this.__replace_contents(src)
    return this
  }
  public sig sort_by(key: Any) -> Array<T> {
    return this.sort_with((a, b) => {
      var ka = key(a)
      var kb = key(b)
      if (ka < kb) return -1
      if (ka > kb) return 1
      return 0
    })
  }

  public sig join(separator: String = "") -> String {
    var output = ""
    var i = 0
    while (i < this.length()) {
      if (i > 0) output = output + separator
      output = output + str(this.items[i])
      i = i + 1
    }
    return output
  }
}

