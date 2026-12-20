# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package maps

# Typed object-oriented facade over Vyron's native ordered dictionary.
# Storage and all lookup/mutation paths are delegated to VM native operations.
private native sig __map_size(data: Any) -> Int = "__vyron_builtin_map_size"
private native sig __map_contains(data: Any, key: Any) -> Bool = "__vyron_builtin_map_contains"
private native sig __map_get(data: Any, key: Any, fallback: Any) -> Any = "__vyron_builtin_map_get"
private native sig __map_set(data: Any, key: Any, value: Any) -> Void = "__vyron_builtin_map_set"
private native sig __map_set_all(data: Any, keys: Any[], value: Any) -> Void = "__vyron_builtin_map_set_all"
private native sig __map_pop(data: Any, key: Any, fallback: Any) -> Any = "__vyron_builtin_map_pop"
private native sig __map_remove(data: Any, key: Any) -> Bool = "__vyron_builtin_map_remove"
private native sig __map_clear(data: Any) -> Void = "__vyron_builtin_map_clear"
private native sig __map_keys(data: Any) -> Any[] = "__vyron_builtin_map_keys"
private native sig __map_values(data: Any) -> Any[] = "__vyron_builtin_map_values"
private native sig __map_entries(data: Any) -> Any[] = "__vyron_builtin_map_entries"
private native sig __map_update(data: Any, other: Any) -> Void = "__vyron_builtin_map_update"
private native sig __map_copy(data: Any) -> Any = "__vyron_builtin_map_copy"
private native sig __map_pop_item(data: Any) -> Any[] = "__vyron_builtin_map_pop_item"
private native sig __map_invert(data: Any) -> Any = "__vyron_builtin_map_invert"

public class Map<K, V> {
  public var storage: Any = {}

  init(initial: Any = {}) {
    this.storage = __map_copy(initial)
  }

  public sig size() -> Int { return __map_size(this.storage) }
  public sig length() -> Int { return this.size() }
  public sig len() -> Int { return this.size() }
  public sig is_empty() -> Bool { return this.size() == 0 }
  public sig empty() -> Bool { return this.is_empty() }

  public sig contains(key: K) -> Bool { return __map_contains(this.storage, key) }
  public sig has(key: K) -> Bool { return this.contains(key) }
  public sig contains_key(key: K) -> Bool { return this.contains(key) }
  public sig contains_value(value: V) -> Bool {
    var all_values = this.values()
    var i = 0
    while (i < all_values.length()) {
      if (all_values[i] == value) return true
      i = i + 1
    }
    return false
  }

  public sig get(key: K, fallback: V? = null) -> V? {
    return __map_get(this.storage, key, fallback)
  }
  public sig get_or_default(key: K, fallback: V) -> V {
    return __map_get(this.storage, key, fallback)
  }
  public sig get_or_insert(key: K, fallback: V) -> V? {
    if (this.contains(key)) return this.get(key)
    __map_set(this.storage, key, fallback)
    return fallback
  }

  public sig set(key: K, value: V) -> maps.Map<K, V> {
    __map_set(this.storage, key, value)
    return this
  }
  public sig put(key: K, value: V) -> maps.Map<K, V> { return this.set(key, value) }
  public sig set_all(keys: K[], value: V) -> maps.Map<K, V> {
    __map_set_all(this.storage, keys, value)
    return this
  }
  public sig put_if_absent(key: K, value: V) -> V? {
    return this.get_or_insert(key, value)
  }
  public sig replace(key: K, value: V) -> Bool {
    if (!this.contains(key)) return false
    __map_set(this.storage, key, value)
    return true
  }
  public sig setdefault(key: K, fallback: V? = null) -> V? {
    return this.get_or_insert(key, fallback)
  }

  public sig pop(key: K, fallback: V? = null) -> V? {
    return __map_pop(this.storage, key, fallback)
  }
  public sig remove(key: K) -> Bool { return __map_remove(this.storage, key) }
  public sig delete(key: K) -> Bool { return this.remove(key) }
  public sig remove_all(keys: K[]) -> Int {
    var removed = 0
    var i = 0
    while (i < keys.length()) {
      if (this.remove(keys[i])) removed = removed + 1
      i = i + 1
    }
    return removed
  }

  public sig clear() -> Void { __map_clear(this.storage) }
  public sig keys() -> K[] { return __map_keys(this.storage) }
  public sig values() -> V[] { return __map_values(this.storage) }
  public sig entries() -> Any[] { return __map_entries(this.storage) }
  public sig items() -> Any[] { return this.entries() }

  public sig update(other: Any) -> maps.Map<K, V> {
    __map_update(this.storage, other.storage)
    return this
  }
  public sig update_dict(other: Any) -> maps.Map<K, V> {
    __map_update(this.storage, other)
    return this
  }
  public sig put_all(other: Any) -> maps.Map<K, V> { return this.update(other) }
  public sig merge(other: Any) -> maps.Map<K, V> {
    var output = this.copy()
    output.update(other)
    return output
  }

  public sig pop_item() -> Any[] { return __map_pop_item(this.storage) }
  public sig copy() -> maps.Map<K, V> { return new Map<K, V>(this.storage) }
  public sig to_dict() -> Any { return __map_copy(this.storage) }
  public sig to_entries() -> Any[] { return this.entries() }
  public sig to_keys() -> K[] { return this.keys() }
  public sig to_values() -> V[] { return this.values() }
  public sig invert() -> maps.Map<V, K> { return new Map<V, K>(__map_invert(this.storage)) }

  public sig equals(other: Any) -> Bool {
    if (this.size() != __map_size(other.storage)) return false
    var all_keys = this.keys()
    var i = 0
    while (i < all_keys.length()) {
      var key = all_keys[i]
      if (!__map_contains(other.storage, key)) return false
      if (this.get(key) != __map_get(other.storage, key, null)) return false
      i = i + 1
    }
    return true
  }
}
