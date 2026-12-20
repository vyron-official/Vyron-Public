# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package capabilities

# capabilities - ask the VM what this program is allowed to do.
#
#   import capabilities
#
#   println(capabilities.mode())                      # "sandbox" | "declared" | "open"
#   if capabilities.has("fs.read", "./data/in.txt") {
#     println(fs.read_text("./data/in.txt"))
#   }
#   capabilities.require("net", "api.example.com:443") # throws if not granted
#
# A program declares what it needs in a header comment, and the VM enforces it:
#
#   #! requires fs.read:./data net:api.example.com:443
#
# Capability names: fs.read, fs.write, fs, net, env, env.write, proc, ffi.
# Details: docs/CAPABILITIES.md

private native sig __cap_mode() -> String = "__vyron_builtin_cap_mode"
private native sig __cap_granted() -> String[] = "__vyron_builtin_cap_granted"
private native sig __cap_has(kind: String, target: String) -> Bool = "__vyron_builtin_cap_has"
private native sig __cap_require(kind: String, target: String) -> Bool = "__vyron_builtin_cap_require"

# "sandbox" (default: deny unless explicitly granted), "declared" (the runner
# granted capabilities with --allow / --allow-declared) or "open" (--no-sandbox).
public sig mode() -> String {
  return __cap_mode()
}

# The active capability grants (empty when no capabilities are granted).
public sig granted() -> String[] {
  return __cap_granted()
}

# True if the program may use `kind` on `target` (target may be "").
public sig has(kind: String, target: String = "") -> Bool {
  return __cap_has(kind, target)
}

# Like has(), but throws a catchable error describing how to grant it.
public sig require(kind: String, target: String = "") -> Bool {
  return __cap_require(kind, target)
}
