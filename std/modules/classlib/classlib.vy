# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package classlib

# Native reflection operations. The descriptors themselves are real instances
# of Class, Field and Method whenever this module is imported.
private native sig __from_id(id: Int) -> Any = "__vyron_builtin_classlib_from_id"
private native sig __has_field(info: Any, name: String) -> Bool = "__vyron_builtin_classlib_has_field"
private native sig __has_method(info: Any, name: String) -> Bool = "__vyron_builtin_classlib_has_method"
private native sig __has_member(info: Any, name: String) -> Bool = "__vyron_builtin_classlib_has_member"
private native sig __get_static(info: Any, name: String) -> Any = "__vyron_builtin_classlib_get_static"
private native sig __field_get(field: Any, target: Any) -> Any = "__vyron_builtin_classlib_field_get"
private native sig __field_set(field: Any, target: Any, value: Any) -> Void = "__vyron_builtin_classlib_field_set"
private native sig __method_call(method: Any, target: Any, arguments: Any[]) -> Any = "__vyron_builtin_classlib_method_call"

public class Field {
  private var owner_class_id: Int = 0
  public var name: String = ""
  public var type: String = "any"
  public var is_static: Bool = false
  public var is_const: Bool = false
  public var is_let: Bool = false
  public var is_final: Bool = false
  private var visibility: Int = 1
  private var accessible: Bool = false
  private var global_slot: Int = -1

  public sig set_accessible(value: Bool) -> Field {
    this.accessible = value
    return this
  }

  public sig get(target: Any = null) -> Any {
    return __field_get(this, target)
  }

  public sig set(target: Any, value: Any) -> Void {
    __field_set(this, target, value)
  }

  public sig set_static(value: Any) -> Void {
    __field_set(this, null, value)
  }
}

public class Method {
  private var owner_class_id: Int = 0
  private var function_id: Int = 0
  public var name: String = ""
  public var arity: Int = 0
  public var is_static: Bool = false
  public var is_async: Bool = false
  private var visibility: Int = 1
  private var accessible: Bool = false

  public sig set_accessible(value: Bool) -> Method {
    this.accessible = value
    return this
  }

  # `target` is ignored for static methods. For instance methods pass either a
  # constructed instance or a class-bound literal such as `User.blank`.
  public sig call(target: Any = null, arguments: Any[] = []) -> Any {
    return __method_call(this, target, arguments)
  }
}

public class Class {
  public var id: Int = 0
  public var name: String = ""
  public var qualified_name: String = ""
  public var fields: String[] = []
  public var methods: String[] = []
  public var static_methods: String[] = []
  public var instance_methods: String[] = []
  public var static_fields: String[] = []
  public var variables: String[] = []
  public var members: String[] = []
  public var interfaces: String[] = []
  public var parent: Any = null
  public var is_interface: Bool = false
  public var is_abstract: Bool = false
  public var is_final: Bool = false
  public var has_constructor: Bool = false
  public var field_objects: Any[] = []
  public var method_objects: Any[] = []
  public var static_field_objects: Any[] = []
  public var static_method_objects: Any[] = []

  public sig get_field(member_name: String) -> Any {
    for field in this.field_objects {
      if field.name == member_name return field
    }
    return null
  }

  public sig get_static_field(member_name: String) -> Any {
    for field in this.static_field_objects {
      if field.name == member_name return field
    }
    return null
  }

  public sig get_method(member_name: String) -> Any {
    for method in this.method_objects {
      if method.name == member_name return method
    }
    return null
  }

  public sig get_static_method(member_name: String) -> Any {
    for method in this.static_method_objects {
      if method.name == member_name return method
    }
    return null
  }

  public sig get_variable(member_name: String) -> Any {
    let field = this.get_field(member_name)
    if field != null return field
    return this.get_static_field(member_name)
  }
}

# Obtain a descriptor from an instance or the class-bound receiver itself.
public sig of(value: Any) -> Any {
  return value.class
}

public sig by_id(id: Int) -> Any {
  return __from_id(id)
}

public sig name(info: Any) -> String { return info.name }
public sig qualified_name(info: Any) -> String { return info.qualified_name }
public sig id(info: Any) -> Int { return info.id }
public sig fields(info: Any) -> String[] { return info.fields }
public sig static_fields(info: Any) -> String[] { return info.static_fields }
public sig variables(info: Any) -> String[] { return info.variables }
public sig get_static(info: Any, name: String) -> Any { return __get_static(info, name) }
public sig methods(info: Any) -> String[] { return info.methods }
public sig static_methods(info: Any) -> String[] { return info.static_methods }
public sig instance_methods(info: Any) -> String[] { return info.instance_methods }
public sig members(info: Any) -> String[] { return info.members }
public sig interfaces(info: Any) -> String[] { return info.interfaces }
public sig parent(info: Any) -> Any { return info.parent }
public sig is_interface(info: Any) -> Bool { return info.is_interface }
public sig is_abstract(info: Any) -> Bool { return info.is_abstract }
public sig is_final(info: Any) -> Bool { return info.is_final }
public sig has_constructor(info: Any) -> Bool { return info.has_constructor }
public sig has_field(info: Any, name: String) -> Bool {
  return __has_field(info, name)
}
public sig has_method(info: Any, name: String) -> Bool {
  return __has_method(info, name)
}
public sig has_member(info: Any, name: String) -> Bool {
  return __has_member(info, name)
}
