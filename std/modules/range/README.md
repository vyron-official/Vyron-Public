# range

Integer ranges with map/filter/reduce helpers.

```
import range
```

range - lazy-ish integer ranges with functional helpers.

  import range
  let r = range.of(0, 10, 2)            # 0,2,4,6,8  (stop is exclusive)
  println(r.to_array())
  println(range.closed(1, 5).sum())     # 15 (inclusive)
  println(range.of(1, 6).map((x) => x * x))
  println(range.of(0, 100).contains(42))

## Public API

- `public class Range`
- `public sig of(start: Int, stop: Int, step: Int = 1) -> Range`
- `public sig closed(start: Int, stop: Int, step: Int = 1) -> Range`
- `public sig upto(count: Int) -> Range`
