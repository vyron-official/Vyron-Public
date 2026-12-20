# classlib

`classlib` exposes runtime class metadata and typed reflection handles. The
`.class` member returns an instance of `classlib.Class` when `classlib` is
imported. For an instance or a class-bound literal, `classlib.of(value)` uses
the same `.class` descriptor path.

```vyron
import classlib

class Account {
  private var secret: String
  private sig reveal() -> String { return this.secret }
  public static var opened: Int = 0
  public sig close() -> Void {}
}

let metadata = Account.class
println(metadata.name)
println(metadata.fields)
println(metadata.static_fields)
println(metadata.methods)
println(metadata.static_methods)

let secret = metadata.get_field("secret")
secret.set_accessible(true)
secret.set(Account.blank, "hidden-value")
println(secret.get(Account.blank))

let opened = metadata.get_static_field("opened")
println(opened.get())
```

`Class` provides `get_field`, `get_static_field`, `get_method`, and
`get_static_method`. These return real `classlib.Field` and `classlib.Method`
instances. `Field.get` / `Field.set` work with a compatible constructed
instance or a class-bound receiver for instance fields. Static fields use
`Field.get()` / `Field.set_static(value)` and retain their module-global
storage. `Method.call(target, arguments)` calls the identified method; pass a
`.blank` instance such as `Account.blank` for an instance method and `null`
for a static method.

Private, protected, and internal fields/methods are described by reflection,
but their values cannot be read/written and methods cannot be invoked until
that exact descriptor has had `set_accessible(true)` called. The access flag is
stored on the descriptor and checked again by the VM against authoritative
bytecode metadata. `set_accessible(false)` revokes the override. Final and
constant fields remain non-writable through reflection.

`Class` exposes `id`, `name`, `qualified_name`, `fields`, `static_fields`,
`variables`, `methods`, `static_methods`, `instance_methods`, `members`,
`interfaces`, `parent`, `is_interface`, `is_abstract`, `is_final`,
`has_constructor`, and the descriptor arrays `field_objects`,
`static_field_objects`, `method_objects`, and `static_method_objects`.
Member names include inherited declarations. Constructors are represented by
`has_constructor`; they are not ordinary `Method` objects and cannot be called
through `.blank` or reflection. Use `new Account(...)` to construct an object.

`ClassName.class` is resolved statically. `instance.class` uses the instance's
runtime class id. Both return a `classlib.Class` instance when the library is
loaded into the program.
