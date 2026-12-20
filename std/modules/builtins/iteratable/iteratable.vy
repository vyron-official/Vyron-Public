# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package iteratable

public interface Iterator<T>
  sig hasNext() -> Bool
  sig next() -> T

public interface Iterable<T>
  sig iterator() -> Any

public interface Indexable<T>
  sig get(index: Int) -> T
  sig set(index: Int, value: T) -> Void
  sig length() -> Int

public interface ReadOnlyIndexable<T>
  sig get(index: Int) -> T
  sig length() -> Int

public interface KeyValueIterator<K, V>
  sig hasNext() -> Bool
  sig nextEntry() -> Array<Any>

public interface KeyValueIterable<K, V>
  sig iterator() -> Any
