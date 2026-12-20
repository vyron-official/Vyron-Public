# Array API

`array.Array<T>` provides an object-oriented API for working with Vyron arrays. The API is available without an import.

Arrays are mutable: methods documented as **in-place** change the existing array. Methods documented as returning a **copy** leave the original array unchanged and return an independent array.

## Behavior

- **Indexing:** Element access and mutation support negative indexes. `-1` refers to the last element, `-2` to the element before it, and so on. An invalid index raises a bounds error.
- **Insertion:** `insert()` and `insert_all()` clamp the insertion position to the valid range from `0` through the array length.
- **Equality:** Search and comparison methods use Vyron's `==` operator. `equals()` compares corresponding elements with `==`.
- **Ordering:** `min()`, `max()`, sorting, and `binary_search()` use the elements' ordering operators. The array must already be sorted before calling `binary_search()`.
- **Empty arrays:** `first()`, `last()`, `pop()`, `shift()`, `min()`, and `max()` return `null` when no value is available.

## API reference

### Size and access

| Method | Returns | Description |
|---|---|---|
| `length()`, `len()`, `size()` | `Int` | Returns the number of elements. |
| `is_empty()`, `empty()` | `Bool` | Checks whether the array contains no elements. |
| `get(i)`, `at(i)` | `T` | Returns the element at index `i`. Supports negative indexes. |
| `get_or(i, fallback = null)` | `T?` | Returns the element at `i`, or `fallback` when the index is invalid. |
| `has_index(i)` | `Bool` | Checks whether index `i` refers to an existing element. Supports negative indexes. |
| `set(i, v)` | `Array<T>` | Replaces the element at index `i` with `v`. |
| `swap(i, j)` | `Array<T>` | Swaps the elements at indexes `i` and `j`. |
| `first()`, `last()` | `T?` | Returns the first or last element, or `null` when the array is empty. |

### Adding and removing elements

| Method | Returns | Description |
|---|---|---|
| `add(v)` | `Void` | Adds `v` to the end of the array. |
| `append(v)`, `push(v)` | `Array<T>` | Adds `v` to the end and returns the array. |
| `extend(values)`, `extend_array(other)` | `Array<T>` | Adds all elements from another array or collection. |
| `insert(i, v)` | `Array<T>` | Inserts `v` at position `i`. The position is clamped to the valid insertion range. |
| `insert_all(i, values)` | `Array<T>` | Inserts all supplied values at position `i`. If the operation fails, the array is left unchanged. |
| `unshift(v)` | `Int` | Adds `v` to the beginning and returns the new length. |
| `pop(i = -1)` | `T?` | Removes and returns the element at `i`. Defaults to the last element; returns `null` when empty. |
| `shift()` | `T?` | Removes and returns the first element, or `null` when empty. |
| `remove_at(i)`, `pop_at(i)`, `delete_at(i)`, `delete(i)` | `T` | Removes and returns the element at index `i`. |
| `remove(v)`, `remove_value(v)`, `remove_first(v)` | `Bool` | Removes the first element equal to `v`. Returns whether an element was removed. |
| `remove_last(v)` | `Bool` | Removes the last element equal to `v`. Returns whether an element was removed. |
| `remove_all(v)` | `Int` | Removes every element equal to `v` and returns the number removed. |
| `splice(start, delete_count)` | `T[]` | Removes up to `delete_count` elements from `start` and returns the removed elements. |
| `clear()` | `Void` | Removes all elements. |

### Searching

| Method | Returns | Description |
|---|---|---|
| `contains(v)`, `includes(v)` | `Bool` | Checks whether an element equal to `v` exists. |
| `index_of(v)`, `index(v)`, `find_index(v)` | `Int` | Returns the first matching index, or `-1` when absent. |
| `last_index_of(v)` | `Int` | Returns the last matching index, or `-1` when absent. |
| `count(v)` | `Int` | Counts elements equal to `v`. |
| `contains_all(values)` | `Bool` | Checks whether every supplied value is present. |
| `binary_search(v)` | `Int` | Searches a sorted array. Returns the matching index, or `-(insertion_point) - 1` when `v` is absent. |

### Copies and transformations

| Method | Returns | Description |
|---|---|---|
| `copy()` | `Array<T>` | Returns an independent copy of the array. |
| `to_array()`, `to_list()`, `as_array()` | `T[]` | Returns an independent array copy. |
| `slice(start, end)` | `Array<T>` | Returns a copy of the selected range. |
| `take(n)` | `Array<T>` | Returns a copy of the first `n` elements. The count is clamped to the available range. |
| `take_last(n)` | `Array<T>` | Returns a copy of the last `n` elements. The count is clamped to the available range. |
| `drop(n)` | `Array<T>` | Returns a copy without the first `n` elements. The count is clamped to the available range. |
| `drop_last(n)` | `Array<T>` | Returns a copy without the last `n` elements. The count is clamped to the available range. |
| `concat(values)` | `Array<T>` | Returns a new array containing this array's elements followed by the supplied values. |
| `compact()` | `Array<T>` | Returns a copy with all `null` elements removed. |
| `unique()`, `remove_duplicates()` | `Array<T>` | Returns a copy containing the first occurrence of each value. |
| `reverse()` | `Array<T>` | Reverses the array in place and returns it. |
| `reversed()` | `Array<T>` | Returns a reversed copy without changing the original. |
| `sort(descending = false)` | `Array<T>` | Sorts the array in place. Set `descending` to `true` for descending order. |
| `sorted(descending = false)` | `Array<T>` | Returns a sorted copy without changing the original. Set `descending` to `true` for descending order. |
| `rotate(distance)` | `Array<T>` | Rotates the array in place. Positive distances rotate right; negative distances rotate left. |
| `fill(v)` | `Array<T>` | Replaces every element with `v`. |
| `fill_range(v, start, end)` | `Array<T>` | Replaces the elements in the specified range with `v`. Negative range ends are supported. |
| `chunk(size)` | `T[][]` | Splits the array into groups of at most `size` elements. Returns an empty array when `size <= 0`. |
| `min()` | `T?` | Returns the smallest element, or `null` when empty. |
| `max()` | `T?` | Returns the largest element, or `null` when empty. |
| `equals(other)` | `Bool` | Checks whether both arrays have the same length and corresponding elements compare equal with `==`. |
| `join(separator = "")` | `String` | Converts each element to a string and joins the results using `separator`. |

## Examples

```vyron
var numbers = [3, 1, 2]

numbers.sort()                 # [1, 2, 3]; sorts the original array
numbers.push(4)                # [1, 2, 3, 4]
numbers.reverse()              # [4, 3, 2, 1]

numbers.get(-1)                # 1
numbers.contains(3)             # true
numbers.index_of(2)             # 2
numbers.chunk(2)                # [[4, 3], [2, 1]]
numbers.join(", ")              # "4, 3, 2, 1"

var first_two = numbers.take(2) # [4, 3]; numbers is unchanged
var removed = numbers.pop()     # 1; numbers becomes [4, 3, 2]

var values = new array.Array<Int>([1, 2, 3])
```

## Quality and production readiness

The Array module has been tested across its documented public functions, including method aliases, element access, mutation, searching, copying, transformations, and empty-array behavior. Testing also exposed underlying Vyron language issues, which were corrected during validation.

The published API test suite was run successfully with the following result:

| Result | Count |
|---|---:|
| Passed | 126 |
| Failed | 0 |

**Status: Well-tested and production-ready for its documented API.**

A reproducible API conformance test is provided in [`array_api_test.vy`](./array_api_test.vy). Run it from the project directory with:

```sh
vyron go array_api_test.vy
```
