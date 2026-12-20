# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package enumset

#
# EnumSet<T> stores enum constants from exactly one enum declaration. The VM's
# enum id, not only the enum's printed name, is used for compatibility checks;
# this also distinguishes same-named enums declared in different modules.
# An empty set can be typed with an enum constant, for example:
# new EnumSet<Mood>([], Mood.HAPPY())
# clear() keeps the type constraint, as typed enum sets normally do.
#
private native sig __is_enum(member: Any) -> Bool = "__vyron_builtin_enumset_is_enum"
private native sig __enum_name(member: Any) -> String = "__vyron_builtin_enumset_enum_name"
private native sig __enum_id(member: Any) -> Int = "__vyron_builtin_enumset_enum_id"
private native sig __validate_type(member: Any, expected_enum_id: Int, expected_enum_name: String) -> Bool = "__vyron_builtin_enumset_validate_type"
private native sig __assert_compatible(left_id: Int, left_name: String, right_id: Int, right_name: String) -> Bool = "__vyron_builtin_enumset_assert_compatible"
private native sig __remove_at(items: Any[], index: Int) -> Any = "__vyron_builtin_array_remove_at"
private native sig __copy(items: Any[]) -> Any[] = "__vyron_builtin_array_copy"

public class EnumSet<T> {
  private var members: Any[] = []
  private var enum_name: String = ""
  private var enum_id: Int = -1

  init(initial: T[] = [], expected_enum: T? = null) {
    if (expected_enum != null) {
      this.enum_name = __enum_name(expected_enum)
      this.enum_id = __enum_id(expected_enum)
    }
    var i = 0
    while (i < initial.length()) {
      this.add(initial[i])
      i = i + 1
    }
  }

  public sig size() -> Int { return this.members.length() }
  public sig length() -> Int { return this.members.length() }
  public sig len() -> Int { return this.members.length() }
  public sig is_empty() -> Bool { return this.members.length() == 0 }
  public sig empty() -> Bool { return this.is_empty() }
  public sig enum_type() -> String { return this.enum_name }

  private sig assert_compatible(other: EnumSet<T>) -> Void {
    __assert_compatible(this.enum_id, this.enum_name, other.enum_id, other.enum_name)
  }
  private sig adopt_type(other: EnumSet<T>) -> Void {
    if (this.enum_id < 0 && other.enum_id >= 0) {
      this.enum_id = other.enum_id
      this.enum_name = other.enum_name
    }
  }

  public sig contains(member: T) -> Bool {
    if (__is_enum(member) == false) return false
    var actual_enum_id = __enum_id(member)
    var actual_enum_name = __enum_name(member)
    if (this.enum_id >= 0 &&
        (actual_enum_id != this.enum_id || actual_enum_name != this.enum_name)) return false
    var i = 0
    while (i < this.members.length()) {
      if (this.members[i] == member) return true
      i = i + 1
    }
    return false
  }

  public sig add(member: T) -> Bool {
    var actual_enum_id = __enum_id(member)
    var actual_enum_name = __enum_name(member)
    if (this.enum_id < 0) {
      this.enum_id = actual_enum_id
      this.enum_name = actual_enum_name
    } else {
      __validate_type(member, this.enum_id, this.enum_name)
    }
    if (this.contains(member)) return false
    this.members.add(member)
    return true
  }

  public sig add_all(values: T[]) -> EnumSet<T> {
    var source = __copy(values)
    var i = 0
    while (i < source.length()) {
      this.add(source[i])
      i = i + 1
    }
    return this
  }

  public sig remove(member: T) -> Bool {
    if (__is_enum(member) == false) return false
    var actual_enum_id = __enum_id(member)
    var actual_enum_name = __enum_name(member)
    if (this.enum_id >= 0 &&
        (actual_enum_id != this.enum_id || actual_enum_name != this.enum_name)) return false
    var i = 0
    while (i < this.members.length()) {
      if (this.members[i] == member) {
        __remove_at(this.members, i)
        return true
      }
      i = i + 1
    }
    return false
  }

  public sig discard(member: T) -> Void { this.remove(member) }
  public sig remove_all(values: T[]) -> EnumSet<T> {
    var source = __copy(values)
    var i = 0
    while (i < source.length()) {
      this.remove(source[i])
      i = i + 1
    }
    return this
  }
  public sig pop() -> T? {
    if (this.is_empty()) return null
    return __remove_at(this.members, this.members.length() - 1)
  }
  # Clearing values preserves the enum constraint of a typed empty set.
  public sig clear() -> Void { this.members = [] }
  public sig values() -> T[] { return __copy(this.members) }
  public sig to_array() -> T[] { return this.values() }
  public sig to_list() -> T[] { return this.values() }
  public sig has(member: T) -> Bool { return this.contains(member) }

  public sig copy() -> EnumSet<T> {
    var output = new EnumSet<T>()
    output.enum_name = this.enum_name
    output.enum_id = this.enum_id
    var source = this.values()
    var i = 0
    while (i < source.length()) {
      output.add(source[i])
      i = i + 1
    }
    return output
  }

  public sig union(other: EnumSet<T>) -> EnumSet<T> {
    this.assert_compatible(other)
    var output = this.copy()
    var right = other.values()
    var i = 0
    while (i < right.length()) {
      output.add(right[i])
      i = i + 1
    }
    if (output.enum_id < 0 && other.enum_id >= 0) {
      output.enum_id = other.enum_id
      output.enum_name = other.enum_name
    }
    return output
  }

  public sig intersection(other: EnumSet<T>) -> EnumSet<T> {
    this.assert_compatible(other)
    var output = this.copy()
    output.members = []
    output.adopt_type(other)
    var i = 0
    while (i < this.members.length()) {
      if (other.contains(this.members[i])) output.members.add(this.members[i])
      i = i + 1
    }
    return output
  }

  public sig difference(other: EnumSet<T>) -> EnumSet<T> {
    this.assert_compatible(other)
    var output = this.copy()
    output.members = []
    output.adopt_type(other)
    var i = 0
    while (i < this.members.length()) {
      if (other.contains(this.members[i]) == false) output.members.add(this.members[i])
      i = i + 1
    }
    return output
  }

  public sig symmetric_difference(other: EnumSet<T>) -> EnumSet<T> {
    this.assert_compatible(other)
    var output = this.difference(other)
    var right = other.values()
    var i = 0
    while (i < right.length()) {
      if (this.contains(right[i]) == false) output.add(right[i])
      i = i + 1
    }
    if (output.enum_id < 0 && other.enum_id >= 0) {
      output.enum_id = other.enum_id
      output.enum_name = other.enum_name
    }
    return output
  }

  public sig update(other: EnumSet<T>) -> EnumSet<T> {
    this.assert_compatible(other)
    this.adopt_type(other)
    var right = other.values()
    var i = 0
    while (i < right.length()) {
      this.add(right[i])
      i = i + 1
    }
    return this
  }

  public sig retain_all(other: EnumSet<T>) -> EnumSet<T> { return this.intersection_update(other) }
  public sig intersection_update(other: EnumSet<T>) -> EnumSet<T> {
    var output = this.intersection(other)
    this.members = output.values()
    this.enum_id = output.enum_id
    this.enum_name = output.enum_name
    return this
  }
  public sig difference_update(other: EnumSet<T>) -> EnumSet<T> {
    var output = this.difference(other)
    this.members = output.values()
    this.enum_id = output.enum_id
    this.enum_name = output.enum_name
    return this
  }
  public sig symmetric_difference_update(other: EnumSet<T>) -> EnumSet<T> {
    var output = this.symmetric_difference(other)
    this.members = output.values()
    this.enum_id = output.enum_id
    this.enum_name = output.enum_name
    return this
  }

  public sig contains_all(other: EnumSet<T>) -> Bool {
    this.assert_compatible(other)
    var right = other.values()
    var i = 0
    while (i < right.length()) {
      if (this.contains(right[i]) == false) return false
      i = i + 1
    }
    return true
  }
  public sig is_subset_of(other: EnumSet<T>) -> Bool { return other.contains_all(this) }
  public sig is_subset(other: EnumSet<T>) -> Bool { return this.is_subset_of(other) }
  public sig is_superset_of(other: EnumSet<T>) -> Bool { return this.contains_all(other) }
  public sig is_superset(other: EnumSet<T>) -> Bool { return this.is_superset_of(other) }
  public sig is_disjoint(other: EnumSet<T>) -> Bool { return this.intersection(other).is_empty() }
  public sig intersection_with(other: EnumSet<T>) -> EnumSet<T> { return this.intersection(other) }
  public sig difference_with(other: EnumSet<T>) -> EnumSet<T> { return this.difference(other) }
  public sig symmetric_difference_with(other: EnumSet<T>) -> EnumSet<T> {
    return this.symmetric_difference(other)
  }
  public sig equals(other: EnumSet<T>) -> Bool {
    this.assert_compatible(other)
    return this.size() == other.size() && this.is_subset_of(other)
  }
}
