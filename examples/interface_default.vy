# Interface default methods. Run: vyron examples/interface_default.vy
# Permissions: none (pure computation, touches nothing outside the VM)
interface Greeter {
  sig name() -> String
  sig greet() -> String { return "Hello, " + this.name() }
}

class English implements Greeter {
  override sig name() -> String { return "world" }
}

class Loud implements Greeter {
  override sig name() -> String { return "VYRON" }
  override sig greet() -> String { return "HEY " + this.name() }
}

println(new English().greet())
println(new Loud().greet())
