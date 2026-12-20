# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package algorithm
import exception

# Generic sequence algorithms. Binary search requires ascending order.

public sig linear_search<T>(items: T[], target: T) -> Int {
  for i in range(len(items)) {
    if items[i] == target { return i }
  }
  return -1
}

public sig binary_search<T>(items: T[], target: T) -> Int {
  var low = 0
  var high = len(items) - 1
  while low <= high {
    let mid = low + (high - low) / 2
    if items[mid] == target { return mid }
    if items[mid] < target { low = mid + 1 }
    else { high = mid - 1 }
  }
  return -1
}

public sig lower_bound<T>(items: T[], target: T) -> Int {
  var low = 0
  var high = len(items)
  while low < high {
    let mid = low + (high - low) / 2
    if items[mid] < target { low = mid + 1 }
    else { high = mid }
  }
  return low
}

public sig upper_bound<T>(items: T[], target: T) -> Int {
  var low = 0
  var high = len(items)
  while low < high {
    let mid = low + (high - low) / 2
    if target < items[mid] { high = mid }
    else { low = mid + 1 }
  }
  return low
}

public sig unique<T>(items: T[]) -> T[] {
  var output: T[] = []
  for item in items {
    if output.contains(item) == false { output.add(item) }
  }
  return output
}

public sig reverse_copy<T>(items: T[]) -> T[] {
  var output: T[] = []
  var i = len(items) - 1
  while i >= 0 {
    output.add(items[i])
    i = i - 1
  }
  return output
}

public sig range_sum(start: Int, stop: Int, step: Int = 1) -> Int {
  if step == 0 { throw new exception.ArgumentException("range_sum step cannot be zero")}
  var total = 0
  var value = start
  if step > 0 {
    while value < stop { total = total + value; value = value + step }
  } else {
    while value > stop { total = total + value; value = value + step }
  }
  return total
}

public sig sum<T>(items: T[]) {
  var total = 0
  for item in items { total = total + item }
  return total
}

public sig min_value<T>(items: T[]) -> T? {
  if len(items) == 0 { return null }
  var result = items[0]
  for i in range(1, len(items)) { if items[i] < result { result = items[i] } }
  return result
}

public sig max_value<T>(items: T[]) -> T? {
  if len(items) == 0 { return null }
  var result = items[0]
  for i in range(1, len(items)) { if items[i] > result { result = items[i] } }
  return result
}

public sig insertion_sort<T>(items: T[], descending: Bool = false) -> T[] {
  var output = []
  for value in items {
    var index = len(output)
    while index > 0 {
      let previous = output[index - 1]
      let should_move = descending ? previous < value : previous > value
      if should_move == false { break }
      index = index - 1
    }
    output.insert(index, value)
  }
  return output
}

public sig zip<T, U>(left: T[], right: U[]) -> Any[] {
  let output = []
  let count = len(left) < len(right) ? len(left) : len(right)
  for i in range(count) { output.add([left[i], right[i]]) }
  return output
}

public sig enumerate<T>(items: T[], start: Int = 0) -> Any[] {
  let output = []
  for i in range(len(items)) { output.add([start + i, items[i]]) }
  return output
}
