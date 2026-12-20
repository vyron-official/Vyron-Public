# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package modulelib

# Runtime module metadata is embedded in bytecode, including cached .vyc runs.
private native sig __modules() -> String[] = "__vyron_builtin_modulelib_modules"
private native sig __has(name: String) -> Bool = "__vyron_builtin_modulelib_has"
private native sig __describe(name: String) -> Any = "__vyron_builtin_modulelib_describe"
private native sig __functions(name: String) -> String[] = "__vyron_builtin_modulelib_functions"
private native sig __classes(name: String) -> String[] = "__vyron_builtin_modulelib_classes"
private native sig __variables(name: String) -> String[] = "__vyron_builtin_modulelib_variables"
private native sig __members(name: String) -> String[] = "__vyron_builtin_modulelib_members"
private native sig __imports(name: String) -> String[] = "__vyron_builtin_modulelib_imports"
private native sig __get(name: String, member: String) -> Any = "__vyron_builtin_modulelib_get"
private native sig __has_member(name: String, member: String) -> Bool = "__vyron_builtin_modulelib_has_member"
private native sig __variable_get(variable: Any) -> Any = "__vyron_builtin_modulelib_variable_get"
private native sig __variable_set(variable: Any, value: Any) -> Void = "__vyron_builtin_modulelib_variable_set"

public class Variable {
  private var module_name: String = ""
  public var name: String = ""
  private var slot: Int = 0
  public var type: String = "any"
  public var is_const: Bool = false
  public var is_let: Bool = false
  public var is_public: Bool = false
  private var accessible: Bool = false

  public sig set_accessible(value: Bool) -> Variable {
    this.accessible = value
    return this
  }

  public sig get() -> Any {
    return __variable_get(this)
  }

  public sig set(value: Any) -> Void {
    __variable_set(this, value)
  }
}

public class Module {
  public var name: String = ""
  public var import_name: String = ""
  public var aliases: String[] = []
  public var imports: String[] = []
  public var variables: String[] = []
  public var variable_info: Any[] = []
  public var functions: String[] = []
  public var classes: String[] = []
  public var enums: String[] = []
  public var members: String[] = []

  public sig get_variable(member_name: String) -> Any {
    for variable in this.variable_info {
      if variable.name == member_name return variable
    }
    return null
  }
}

public sig modules() -> String[] { return __modules() }
public sig has_module(name: String) -> Bool { return __has(name) }
public sig describe(name: String) -> Any { return __describe(name) }
public sig functions(name: String) -> String[] { return __functions(name) }
public sig classes(name: String) -> String[] { return __classes(name) }
public sig variables(name: String) -> String[] { return __variables(name) }
public sig members(name: String) -> String[] { return __members(name) }
public sig imports(name: String) -> String[] { return __imports(name) }
# Only public variables can be read through this convenience API. Private
# variables are available as Variable descriptors and require set_accessible.
public sig get(name: String, member: String) -> Any { return __get(name, member) }
public sig has_member(name: String, member: String) -> Bool {
  return __has_member(name, member)
}
