# Vyron Map Module

`map.Map<K, V>` is Vyron's standard object-oriented interface for working with dictionaries. It provides a consistent API for storing, retrieving, updating, searching, and transforming key-value collections.

Maps preserve insertion order. Keys follow Vyron's dictionary equality and key-handling rules.

## Features

- Create maps with or without initial entries.
- Store, retrieve, replace, and remove key-value pairs.
- Check for keys and values.
- Retrieve keys, values, and key-value pairs in insertion order.
- Update maps from other maps or dictionaries.
- Create independent copies and merged maps.
- Compare mappings by their contents, regardless of insertion order.
- Use supported key and value types, including integer and boolean keys.

## Creating a map

```vyron
var users = new map.Map<String, Int>()

users.set("Samuel", 25)
users.put("Ada", 30)

println(users.get("Samuel"))  # 25
println(users.size())         # 2
```

You can initialize a map from a dictionary:

```vyron
var scores = new map.Map<String, Int>({
    "Ada": 95,
    "Grace": 98
})

println(scores.get("Grace"))  # 98
```

The constructor copies the supplied dictionary. Later changes to the original dictionary do not change the new map.

## API reference

### Size and state

| Method | Returns | Description |
|---|---|---|
| `size()` | `Int` | Returns the number of entries. |
| `length()` | `Int` | Alias of `size()`. |
| `len()` | `Int` | Alias of `size()`. |
| `is_empty()` | `Bool` | Returns whether the map has no entries. |
| `empty()` | `Bool` | Alias of `is_empty()`. |

### Lookup and membership

| Method | Returns | Description |
|---|---|---|
| `contains(key)` | `Bool` | Checks whether a key exists. |
| `has(key)` | `Bool` | Alias of `contains()`. |
| `contains_key(key)` | `Bool` | Alias of `contains()`. |
| `contains_value(value)` | `Bool` | Checks whether any entry has the given value. |
| `get(key, fallback = null)` | `V?` | Gets a value, or the fallback if the key is absent. |
| `get_or_default(key, fallback)` | `V` | Gets a value, or the supplied fallback. |
| `get_or_insert(key, fallback)` | `V?` | Gets the existing value or inserts and returns the fallback. |

### Insertion and replacement

| Method | Returns | Description |
|---|---|---|
| `set(key, value)` | `Map<K, V>` | Inserts or replaces an entry. Returns the map for chaining. |
| `put(key, value)` | `Map<K, V>` | Alias of `set()`. |
| `set_all(keys, value)` | `Map<K, V>` | Assigns the same value to every supplied key. |
| `put_if_absent(key, value)` | `V?` | Inserts only when the key does not already exist; returns the resulting value. |
| `replace(key, value)` | `Bool` | Replaces an existing entry; returns `false` if the key is absent. |
| `setdefault(key, fallback = null)` | `V?` | Returns the existing value or inserts and returns the fallback. |

### Removal and clearing

| Method | Returns | Description |
|---|---|---|
| `pop(key, fallback = null)` | `V?` | Removes a key and returns its value, or the fallback if absent. |
| `remove(key)` | `Bool` | Removes a key; reports whether it existed. |
| `delete(key)` | `Bool` | Alias of `remove()`. |
| `remove_all(keys)` | `Int` | Removes the supplied keys and returns the number removed. |
| `pop_item()` | `Any[]` | Removes and returns the most recently inserted entry as `[key, value]`; returns `[]` when empty. |
| `clear()` | `Void` | Removes all entries. |

### Keys, values, and entries

| Method | Returns | Description |
|---|---|---|
| `keys()` | `K[]` | Returns the keys in insertion order. |
| `values()` | `V[]` | Returns the values in corresponding insertion order. |
| `entries()` | `Any[]` | Returns key-value pairs in insertion order. |
| `items()` | `Any[]` | Alias of `entries()`. |

### Updating and merging

| Method | Returns | Description |
|---|---|---|
| `update(other)` | `Map<K, V>` | Copies entries from another map into this map. |
| `update_dict(other)` | `Map<K, V>` | Copies entries from a dictionary into this map. |
| `put_all(other)` | `Map<K, V>` | Alias of `update()`. |
| `merge(other)` | `Map<K, V>` | Returns a new map containing entries from both maps. Values from `other` take precedence for duplicate keys. |

### Copying, conversion, and comparison

| Method | Returns | Description |
|---|---|---|
| `copy()` | `Map<K, V>` | Returns an independent map with the same entries. |
| `to_dict()` | `Any` | Returns an independent dictionary containing the entries. |
| `to_entries()` | `Any[]` | Returns the key-value pairs. |
| `to_keys()` | `K[]` | Returns the keys. |
| `to_values()` | `V[]` | Returns the values. |
| `invert()` | `Map<V, K>` | Creates a map with each value used as a key and each key used as a value. |
| `equals(other)` | `Bool` | Checks whether two maps contain the same keys and corresponding values. |

## Examples

### Updating values

```vyron
var inventory = new map.Map<String, Int>()

inventory.set("apples", 10)
inventory.set("oranges", 5)

inventory.set("apples", 12)
inventory.put_if_absent("bananas", 7)

println(inventory.get("apples"))   # 12
println(inventory.get("bananas"))  # 7
```

### Safe lookup with a fallback

```vyron
var settings = new map.Map<String, String>()

var theme = settings.get("theme", "light")
var language = settings.get_or_default("language", "en")

println(theme)
println(language)
```

### Inspecting entries

```vyron
var profile = new map.Map<String, Any>({
    "name": "Ada",
    "active": true
})

for key in profile.keys()
    println(key)

for value in profile.values()
    println(value)

for entry in profile.entries()
    println(entry[0])
    println(entry[1])
```

### Merging maps

```vyron
var defaults = new map.Map<String, Int>({
    "width": 800,
    "height": 600
})

var custom = new map.Map<String, Int>({
    "width": 1280
})

var options = defaults.merge(custom)

println(options.get("width"))   # 1280
println(options.get("height"))  # 600
println(defaults.get("width"))  # 800; original is unchanged
```

### Copying and converting

```vyron
var original = new map.Map<String, Int>({
    "first": 1,
    "second": 2
})

var duplicate = original.copy()
var dictionary = original.to_dict()

duplicate.set("third", 3)

println(original.contains("third"))  # false
println(duplicate.contains("third")) # true
```

### Removing entries

```vyron
var tasks = new map.Map<String, Bool>({
    "build": true,
    "test": true,
    "deploy": false
})

if tasks.remove("deploy")
    println("Deployment entry removed")

var last = tasks.pop_item()
println(last)
```

## Behavior notes

- **Insertion order:** `keys()`, `values()`, and `entries()` follow insertion order. Replacing an existing key updates its value without creating a duplicate entry.
- **Missing keys:** `get()` and `pop()` return `null` by default when a key is absent. Supply a fallback to use a different result.
- **Conditional insertion:** `put_if_absent()`, `get_or_insert()`, and `setdefault()` preserve an existing value.
- **Replacement:** `replace()` does not insert a missing key.
- **Merging:** `merge()` creates a new map. The receiving map and the supplied map remain unchanged; values from the right-hand map win on duplicate keys.
- **Copying:** `copy()` and `to_dict()` produce independent containers. This does not promise recursive cloning of objects stored as values.
- **Equality:** `equals()` compares mapping contents. Maps with the same key-value pairs compare equal even if their insertion orders differ.
- **Inversion:** If multiple entries have the same value, the resulting inverted map can hold only one entry for that key; later entries replace earlier ones.
- **Falsy values:** Values such as `0`, `false`, and `""` are valid stored values and are not treated as missing entries.

## Testing and readiness

The Map API test suite was executed against Vyron and verified the documented public behavior.

| Result | Count |
|---|---:|
| Passed | **119** |
| Failed | **0** |
| Overall result | **ALL MAP API TESTS PASSED** |

The test run covered construction, lookup, insertion, replacement, removal, collection views, updates, merging, copying, conversion, inversion, equality, insertion order, falsy values, and empty-map behavior.

**Status: Well-tested and production-ready**, based on the recorded 119 passing checks. Continued regression testing across supported platforms and future releases is recommended.
