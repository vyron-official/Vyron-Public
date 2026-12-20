# algorithm

Generic algorithms over Vyron arrays. Sorting and binary-search functions require values that support ordering; `binary_search`, `lower_bound`, and `upper_bound` expect ascending input.

```vy
import algorithm
let items = [1, 3, 3, 7, 9]
let at = algorithm.binary_search(items, 7)
let first_three = algorithm.lower_bound(items, 3)
let sorted = algorithm.insertion_sort([4, 1, 3])
let pairs = algorithm.enumerate(["a", "b"], 1)
```

Exports include linear/binary search, bounds, `unique`, reverse copy, range sum, generic sum/min/max, insertion sort, `zip`, and `enumerate`.
