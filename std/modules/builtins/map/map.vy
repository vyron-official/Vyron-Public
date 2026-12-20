# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package map

#
# Map<K, V> provides an object-oriented interface for Vyron dictionaries.
# All dictionary reads and mutations are performed by the language's native
# map operations, while this class exposes a consistent typed API.
#

private native sig __size(data: Any) -> Int = "__vyron_builtin_map_size"
private native sig __contains(data: Any, key: Any) -> Bool = "__vyron_builtin_map_contains"
private native sig __get(data: Any, key: Any, fallback: Any) -> Any = "__vyron_builtin_map_get"
private native sig __set(data: Any, key: Any, value: Any) -> Void = "__vyron_builtin_map_set"
private native sig __set_all(data: Any, keys: Any[], value: Any) -> Void = "__vyron_builtin_map_set_all"
private native sig __put_if_absent(data: Any, key: Any, value: Any) -> Any = "__vyron_builtin_map_put_if_absent"
private native sig __replace(data: Any, key: Any, value: Any) -> Bool = "__vyron_builtin_map_replace"
private native sig __setdefault(data: Any, key: Any, fallback: Any) -> Any = "__vyron_builtin_map_setdefault"
private native sig __pop(data: Any, key: Any, fallback: Any) -> Any = "__vyron_builtin_map_pop"
private native sig __remove(data: Any, key: Any) -> Bool = "__vyron_builtin_map_remove"
private native sig __remove_all(data: Any, keys: Any[]) -> Int = "__vyron_builtin_map_remove_all"
private native sig __clear(data: Any) -> Void = "__vyron_builtin_map_clear"
private native sig __keys(data: Any) -> Any[] = "__vyron_builtin_map_keys"
private native sig __values(data: Any) -> Any[] = "__vyron_builtin_map_values"
private native sig __entries(data: Any) -> Any[] = "__vyron_builtin_map_entries"
private native sig __update(data: Any, other: Any) -> Void = "__vyron_builtin_map_update"
private native sig __copy(data: Any) -> Any = "__vyron_builtin_map_copy"
private native sig __pop_item(data: Any) -> Any[] = "__vyron_builtin_map_pop_item"
private native sig __invert(data: Any) -> Any = "__vyron_builtin_map_invert"

public class Map<K, V> {
  internal var data: Any = {}

  init(initial: Any = {}) {
    this.data = __copy(initial)
  }

  # Size and state.
  public sig size() -> Int { return __size(this.data) }
  public sig length() -> Int { return __size(this.data) }
  public sig len() -> Int { return __size(this.data) }
  public sig is_empty() -> Bool { return __size(this.data) == 0 }
  public sig empty() -> Bool { return __size(this.data) == 0 }

  # Lookup.
  public sig contains(key: K) -> Bool { return __contains(this.data, key) }
  public sig has(key: K) -> Bool { return __contains(this.data, key) }
  public sig contains_key(key: K) -> Bool { return __contains(this.data, key) }
  public sig contains_value(value: V) -> Bool {
    var all_values = __values(this.data)
    var i = 0
    while (i < all_values.length()) {
      if (all_values[i] == value) return true
      i = i + 1
    }
    return false
  }

  public sig get(key: K, fallback: V? = null) -> V? {
    return __get(this.data, key, fallback)
  }
  public sig get_or_default(key: K, fallback: V) -> V {
    return __get(this.data, key, fallback)
  }
  public sig get_or_insert(key: K, fallback: V) -> V? {
    return __put_if_absent(this.data, key, fallback)
  }

  # Insertion and replacement.
  public sig set(key: K, value: V) -> Map<K, V> {
    __set(this.data, key, value)
    return this
  }
  public sig set_all(keys: K[], value: V) -> Map<K, V> {
    __set_all(this.data, keys, value)
    return this
  }
  public sig put(key: K, value: V) -> Map<K, V> {
    __set(this.data, key, value)
    return this
  }
  public sig put_if_absent(key: K, value: V) -> V? {
    return __put_if_absent(this.data, key, value)
  }
  public sig replace(key: K, value: V) -> Bool {
    return __replace(this.data, key, value)
  }
  public sig setdefault(key: K, fallback: V? = null) -> V? {
    return __setdefault(this.data, key, fallback)
  }

  # Removal.
  public sig pop(key: K, fallback: V? = null) -> V? {
    return __pop(this.data, key, fallback)
  }
  public sig remove(key: K) -> Bool { return __remove(this.data, key) }
  public sig delete(key: K) -> Bool { return __remove(this.data, key) }
  public sig remove_all(keys: K[]) -> Int {
    return __remove_all(this.data, keys)
  }
  public sig clear() -> Void { __clear(this.data) }

  # Collection views.
  public sig keys() -> K[] { return __keys(this.data) }
  public sig values() -> V[] { return __values(this.data) }
  public sig entries() -> Any[] { return __entries(this.data) }
  public sig items() -> Any[] { return __entries(this.data) }

  # Updates and non-mutating transformations.
  public sig update(other: Map<K, V>) -> Map<K, V> {
    __update(this.data, other.to_dict())
    return this
  }
  public sig update_dict(other: Any) -> Map<K, V> {
    __update(this.data, other)
    return this
  }
  public sig put_all(other: Map<K, V>) -> Map<K, V> {
    __update(this.data, other.to_dict())
    return this
  }
  public sig merge(other: Map<K, V>) -> Map<K, V> {
    var output = new Map<K, V>(this.data)
    __update(output.data, other.to_dict())
    return output
  }

  public sig pop_item() -> Any[] { return __pop_item(this.data) }

  # Copies and conversions.
  public sig copy() -> Map<K, V> {
    return new Map<K, V>(this.data)
  }
  public sig to_dict() -> Any { return __copy(this.data) }
  public sig to_entries() -> Any[] { return __entries(this.data) }
  public sig to_keys() -> K[] { return __keys(this.data) }
  public sig to_values() -> V[] { return __values(this.data) }

  public sig invert() -> Map<V, K> {
    return new Map<V, K>(__invert(this.data))
  }

  public sig equals(other: Map<K, V>) -> Bool {
    if (__size(this.data) != __size(other.to_dict())) return false
    var all_keys = __keys(this.data)
    var i = 0
    while (i < all_keys.length()) {
      var key = all_keys[i]
      if (__contains(other.to_dict(), key) == false) return false
      if (__get(this.data, key, null) != __get(other.to_dict(), key, null)) return false
      i = i + 1
    }
    return true
  }
}

