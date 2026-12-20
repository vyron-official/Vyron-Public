# modulelib

`modulelib` exposes the compiled module graph and module-level declarations.
Reflection metadata is serialized into `.vyc` bytecode, so source and cached
execution have the same module inventory.

```vyron
import modulelib

let info = modulelib.describe("my_package")
println(modulelib.modules())
println(info.imports)
println(info.variables)
println(info.variable_info)
println(info.functions)
println(info.classes)

let config = info.get_variable("configuration")
println(config.get())
```

`describe` returns an instance of `modulelib.Module` when `modulelib` is
imported. `Module.get_variable(name)` returns a typed `modulelib.Variable`
handle. `Variable.get()` and `Variable.set(value)` read or write that variable.
Public variables are accessible immediately. A private, protected, or internal
variable requires `variable.set_accessible(true)` before `get` or `set`.
The VM checks the descriptor's access flag against serialized module metadata.
Constant variables remain non-writable through reflection.

The descriptor includes aliases, imports, variables, variable metadata,
functions, classes, enums, and member names. `modulelib.get(module, name)` is
a convenience API for public variables only. The reflection API describes the
modules included in the currently loaded compiled program, not arbitrary
source files on disk.
