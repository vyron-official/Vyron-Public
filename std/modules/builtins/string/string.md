# Vyron String Module

`string.Str` provides Vyron's object-oriented API for inspecting, transforming, searching, comparing, parsing, and decomposing strings.

Primitive string values expose the string methods directly. An explicit wrapper can also be created with `new string.Str(value)`.

String methods return ordinary Vyron values. String transformations return primitive `String` values, so their results can be used directly in expressions and chained with other string methods.

## String behavior

The following behavior is part of the current public API:

- **Byte-based indexing:** Lengths, indexes, offsets, widths, and slice boundaries are measured in bytes, not Unicode code points or grapheme clusters.
- **ASCII case handling:** Case conversion and character predicates use ASCII rules. Non-ASCII UTF-8 bytes are preserved by case conversion.
- **UTF-8-shaped decomposition:** `reverse()` and `chars()` walk UTF-8-shaped sequences. They do not perform Unicode normalization or grapheme-cluster segmentation.
- **Comparison:** `compare()` performs bytewise lexicographic comparison.
- **Numeric parsing:** `to_int()` supports bases from 2 through 36. Invalid or out-of-range values are reported as errors.
- **Joining:** `join()` supports `String`, `Char`, and `Int` elements.

## API reference

### Information and conversion

| Method | Returns | Description |
|---|---|---|
| `length()`, `len()`, `size()` | `Int` | Returns the string length in bytes. |
| `is_empty()`, `empty()` | `Bool` | Checks whether the string has zero bytes. |
| `is_blank()` | `Bool` | Checks whether the string contains only whitespace according to the module's ASCII whitespace rules. |
| `to_string()` | `String` | Returns the wrapped string value. |
| `hash()` | `Int` | Returns the string hash. Equal strings produce the same hash. |
| `is_not_empty()` | `Bool` | Checks whether the string contains at least one byte. |
| `is_not_blank()` | `Bool` | Returns the opposite of `is_blank()`. |
| `default_if_empty(fallback)` | `String` | Returns `fallback` when the string is empty; otherwise returns the original string. |
| `default_if_blank(fallback)` | `String` | Returns `fallback` when the string is blank; otherwise returns the original string. |

### Case conversion

| Method | Returns | Description |
|---|---|---|
| `upper()`, `uppercase()` | `String` | Converts ASCII letters to uppercase. |
| `lower()`, `lowercase()` | `String` | Converts ASCII letters to lowercase. |
| `swapcase()` | `String` | Swaps the case of ASCII letters. |
| `capitalize()` | `String` | Capitalizes the string according to the module's ASCII case rules. |
| `title()` | `String` | Converts text to title case according to the module's ASCII case rules. |

### Trimming and prefix/suffix removal

| Method | Returns | Description |
|---|---|---|
| `trim()`, `strip()` | `String` | Removes surrounding whitespace. |
| `lstrip()`, `trim_start()` | `String` | Removes leading whitespace. |
| `rstrip()`, `trim_end()` | `String` | Removes trailing whitespace. |
| `remove_prefix(part)` | `String` | Removes `part` from the beginning when it is present. Otherwise returns the original string. |
| `remove_suffix(part)` | `String` | Removes `part` from the end when it is present. Otherwise returns the original string. |

### Searching

| Method | Returns | Description |
|---|---|---|
| `contains(part)`, `includes(part)` | `Bool` | Checks whether `part` occurs in the string. |
| `starts_with(part)`, `startswith(part)` | `Bool` | Checks whether the string begins with `part`. |
| `ends_with(part)`, `endswith(part)` | `Bool` | Checks whether the string ends with `part`. |
| `index_of(part, from = 0)`, `find(part, from = 0)` | `Int` | Returns the first matching character index at or after `from`, or `-1` when absent. |
| `last_index_of(part)` | `Int` | Returns the last matching character index, or `-1` when absent. |
| `count(part)` | `Int` | Counts non-overlapping occurrences of `part`. |

### Construction and transformation

| Method | Returns | Description |
|---|---|---|
| `replace(from, to)` | `String` | Replaces every occurrence of `from` with `to`. |
| `replace_first(from, to)` | `String` | Replaces only the first occurrence of `from` with `to`. |
| `remove(part)` | `String` | Removes every occurrence of `part`. |
| `repeat(n)` | `String` | Repeats the string `n` times. |
| `concat(other)`, `append(other)` | `String` | Returns this string followed by `other`. |
| `reverse()` | `String` | Returns the string in reverse UTF-8-shaped sequence order. It does not mutate the original string. |
| `pad_left(width, fill = " ")` | `String` | Pads the beginning to the requested width. |
| `pad_right(width, fill = " ")` | `String` | Pads the end to the requested width. |
| `center(width, fill = " ")` | `String` | Pads both sides to center the string within the requested width. |
| `ensure_prefix(prefix)` | `String` | Adds `prefix` only when it is not already present. |
| `ensure_suffix(suffix)` | `String` | Adds `suffix` only when it is not already present. |
| `wrap(prefix, suffix)` | `String` | Returns `prefix + value + suffix`. |
| `truncate(max_bytes, suffix = "...")` | `String` | Limits the result to `max_bytes`, adding the suffix when truncation is needed. The suffix is shortened when necessary to fit. A negative limit returns the original string. |

### Slicing and character access

| Method | Returns | Description |
|---|---|---|
| `substring(start, length = -1)` | `String` | Extracts up to `length` bytes from `start`. A negative length extracts through the end. |
| `slice(begin, end)` | `String` | Extracts the byte range from `begin` up to, but not including, `end`. Omitting `end` selects through the end of the string. |
| `char_at(index)` | `Char` | Returns the character value at the requested character index. |
| `take(count)` | `String` | Returns the first `count` bytes. Negative counts produce an empty string; counts at least as large as the string length return the original string. |
| `left(count)` | `String` | Alias for `take(count)`. |
| `drop(count)` | `String` | Removes the first `count` bytes. Non-positive counts return the original string; counts at least as large as the length return an empty string. |
| `right(count)` | `String` | Returns the last `count` bytes. Non-positive counts produce an empty string; counts at least as large as the length return the original string. |

### Character predicates

These predicates use ASCII classification rules. Empty strings do not satisfy the all-character predicates.

| Method | Returns | Description |
|---|---|---|
| `is_digit()` | `Bool` | Checks whether all characters are digits. |
| `is_alpha()` | `Bool` | Checks whether all characters are alphabetic. |
| `is_alnum()` | `Bool` | Checks whether all characters are alphanumeric. |
| `is_space()` | `Bool` | Checks whether all characters are whitespace. |
| `is_upper()` | `Bool` | Checks whether all cased letters are uppercase according to the ASCII predicate. |
| `is_lower()` | `Bool` | Checks whether all cased letters are lowercase according to the ASCII predicate. |

### Comparison

| Method | Returns | Description |
|---|---|---|
| `equals(other)` | `Bool` | Checks exact string equality. |
| `equals_ignore_case(other)` | `Bool` | Checks equality while ignoring ASCII letter case. |
| `compare(other)` | `Int` | Returns a negative value, zero, or a positive value according to bytewise lexicographic ordering. |

### Numeric parsing

| Method | Returns | Description |
|---|---|---|
| `to_int(base = 10)` | `Int` | Parses an integer using a base from 2 through 36. Invalid input, an invalid base, or an out-of-range value is reported as an error. |
| `to_float()` | `Float` | Parses a floating-point number. Invalid or out-of-range input is reported as an error. |

### Decomposition and joining

| Method | Returns | Description |
|---|---|---|
| `split(sep = "", limit = -1)` | `Any[]` | Splits the string using `sep`, subject to `limit`. |
| `lines()` | `Any[]` | Returns the string's lines. |
| `split_lines()` | `Any[]` | Alias for `lines()`. |
| `chars()` | `Any[]` | Returns UTF-8-shaped character sequences. This does not perform grapheme-cluster segmentation. |
| `join(items)` | `String` | Joins supported `String`, `Char`, and `Int` values using the current string as the separator. |

### Delimiter extraction

| Method | Returns | Description |
|---|---|---|
| `before(delimiter)` | `String` | Returns the text before the first delimiter. If absent, returns the original string. |
| `after(delimiter)` | `String` | Returns the text after the first delimiter. If absent, returns an empty string. |
| `before_last(delimiter)` | `String` | Returns the text before the last delimiter. If absent, returns the original string. |
| `after_last(delimiter)` | `String` | Returns the text after the last delimiter. If absent, returns an empty string. |

## Examples

### Wrapper construction

```vyron
var text = new string.Str("  Vyron Language  ")

text.value                  # "  Vyron Language  "
text.length()               # byte length
text.to_string()            # "  Vyron Language  "
```

### Primitive string methods and chaining

```vyron
var result = "  vyron language  ".trim().title()
println(result)              # "Vyron Language"

var normalized = "HELLO".lower().replace("hello", "welcome")
println(normalized)          # "welcome"
```

### Searching and extraction

```vyron
var path = "src/compiler/parser.vy"

path.starts_with("src/")    # true
path.ends_with(".vy")       # true
path.before_last("/")       # "src/compiler"
path.after_last("/")        # "parser.vy"
```

### Padding, truncation, and joining

```vyron
var name = "Vyron"

name.pad_left(8, "0")       # "000Vyron"
name.center(9, "-")         # "--Vyron--"
"A long description".truncate(10)  # "A long..."

", ".join(["compiler", "runtime", "stdlib"])
# "compiler, runtime, stdlib"
```

### Numeric conversion

```vyron
var decimal = "125".to_int()
var hexadecimal = "7D".to_int(16)
var ratio = "3.14159".to_float()
```

## Verification

The String API test suite completed successfully in the Vyron Termux environment.

| Result | Count |
|---|---:|
| Passed | **146** |
| Failed | **0** |
| Overall result | **ALL STRING API TESTS PASSED** |

The reported test run covers wrapper construction, documented methods and aliases, transformations, byte-oriented slicing, predicates, comparison, numeric parsing, decomposition, joining, convenience helpers, and primitive-string method dispatch and chaining.

**Status: Well-tested and production-ready**, based on the recorded 146-pass, zero-failure API test run. As with any software component, continued regression testing is recommended as Vyron evolves.
