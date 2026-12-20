# The Vyron Language Specification

Version 0.9.9-beta.2 · Licence: Vyron Commercial License 1.0 · Bytecode format 11 · Bytecode ABI 3

> **Write once. Run anywhere. Trust what you run.**

This document specifies the Vyron language, the Vyron Virtual Machine (VVM), the
`.vyc` bytecode format and the capability system. Every example below is run on
the real VM by `tests/spec/run_spec.sh`; the **Output** blocks are captured from
that run, not written by hand. If an example and the prose ever disagree, the
example is the truth and the prose is a bug.

Status words: **must** = required of every conforming implementation;
**reserved** = recognised by the lexer but rejected by this release.

## 1. Overview

A Vyron program is a UTF-8 text file (`.vy`), compiled to a portable bytecode
image (`.vyc`) that the VVM executes, with the KyronJIT compiling hot code to
native machine code. The same `.vyc` runs on any host that has a conforming VVM.
A program can declare, up front, which parts of the outside world it needs. The
VM enforces that declaration (section 11).

Run a program:

```text
vyron app.vy                    compile (with cache) and run
vyronc app.vy -o app.vyc        compile to bytecode
vyron app.vyc                   run bytecode
vyron --sandbox app.vy          run with every capability denied
```

## 2. Lexical structure

**Source text.** UTF-8. Statements end at a newline or `;`. Blocks use braces.

**Comments.** `#` starts a comment that runs to the end of the line. A comment
line starting with `#!` followed by `requires` is a *capability declaration*
(section 11); any other `#!` line (such as a shebang) is an ordinary comment.

**Keywords** (reserved words, cannot be used as identifiers):

```text
package import from as class interface enum sig sig annotation init var let const
if else elif while do for in is switch when case default break continue return
throw try catch finally defer throws permits sealed public private protected
internal static final abstract override match yield record operator extension
where typealias extern volatile transient suspend lambda async native
synchronized implements extends this self super await new Bool Int Float String
Char Void Any null true false BigInt BigFloat blank
```

`record` is **reserved**: using it reports *"keyword 'record' is reserved but is
not supported yet"*. `extension` is likewise not usable in this release.

**Operators and punctuation:**

```text
+ - * / % ** //  = += -= *= /= %= **= //= &= |= ^= <<= >>= >>>= ??= &&= ||=
== != < <= > >=  && || ! and or not  & | ^ ~ << >> >>>  ?? ?. ? :  -> =>  :: ..
... . , ; ( ) { } [ ]
```

**Literals.** Integers: decimal (`1_000` allows `_`), hexadecimal `0xff`, binary
`0b11`. Big integers carry an `n` suffix (`123n`). Floats: `2.5`, `1e3`.
Strings: `"..."` with `${expr}` interpolation, and `"""..."""` multi-line.
Characters: `'x'`. Booleans `true`/`false`. `null`.

## 3. Types and values

```vyron
println(typeof(1))
println(typeof(1.5))
println(typeof("s"))
println(typeof('c'))
println(typeof(true))
println(typeof(null))
println(typeof([1, 2]))
println(typeof({"k": 1}))
println(typeof(12345678901234567890n))
```

Output:

```text
int
float
string
char
bool
null
array[int]
dict
bigint
```

The runtime types are `int` (64-bit signed), `float` (IEEE-754 double), `bigint`
(arbitrary precision), `string`, `char`, `bool`, `null`, `array[T]`, `dict` and
functions. `typeof(v)` returns the type name as a string.

## 4. Operators

```vyron
println(7 / 2)
println(-7 / 2)
println(7 // 2)
println(-7 // 2)
println(7 % 3)
println(2 ** 10)
println(5 / 2.0)
println(1 << 4)
println(5 & 3)
println(5 | 3)
println(5 ^ 3)
println(0xff + 0b11 + 1_000)
println(9223372036854775807 + 1)
```

Output:

```text
3
-3
3
-4
1
1024
2.5
16
1
7
6
1258
9223372036854775808
```

- `/` on two integers is **truncating** integer division (`-7 / 2` is `-3`);
  `//` is **floor** division (`-7 // 2` is `-4`); `/` with a float operand is
  floating-point division.
- Integer arithmetic **never wraps**: a result that does not fit in 64 bits is
  promoted to `bigint` (`9223372036854775807 + 1` is `9223372036854775808`).
- `*` binds tighter than `+`. Use parentheses when in doubt.

```vyron
println(true and false)
println(true or false)
println(not true)
println(1 < 2 && 2 < 3)
println(null ?? "default")
println(1 < 2 ? "yes" : "no")
let o = null
println(o?.name)
```

Output:

```text
false
true
false
true
default
yes
null
```

`and`, `or`, `not` are spellings of `&&`, `||`, `!`. `a ?? b` yields `b` when `a`
is `null`. `a?.b` yields `null` when `a` is `null`. `c ? x : y` is the
conditional expression.

## 5. Bindings

```vyron
var x = 5
x += 1
let y: Int = 7
const Z = 3
println(x + y * Z)
let frozen = [1, 2, 3]
try { frozen.push(4) } catch e { println("let is deeply immutable") }
var open = [1, 2, 3]
open.push(4)
println(open)
```

Output:

```text
27
let is deeply immutable
[1, 2, 3, 4]
```

- `var` declares a mutable binding; `let` an immutable one; `const` a constant.
- Objects held by a `let` binding are **deeply immutable**: mutating them throws
  a runtime error. This is what lets threads share frozen values safely.
- Type annotations (`let y: Int = 7`) are checked at compile time.

## 6. Strings and collections

```vyron
let s = "hello"
println(s.length())
println(s.upper())
println(s[1])
println(s.slice(1, 3))
println("x=${1 + 2}")
println("a,b,c".split(","))
println(", ".join(["x", "y"]))
println("Hello".replace("l", "L"))
println("hello".contains("ell"))
println("  padded  ".trim())
println("""two
lines""")
```

Output:

```text
5
HELLO
e
el
x=3
[a, b, c]
x, y
HeLLo
true
padded
two
lines
```

```vyron
var a = [3, 1, 2]
a.push(4)
println(a)
println(a.length())
println(a.slice(0, 2))
var m = {"k": 1, "j": 2}
m["z"] = 3
println(m["k"])
println(m.keys())
for i in 0..3 { println(i) }
for v in [10, 20] { println(v) }
```

Output:

```text
[3, 1, 2, 4]
4
[3, 1]
1
[k, j, z]
0
1
2
10
20
```

Ranges `a..b` are half-open: `0..3` yields `0, 1, 2`. Iteration uses `for x in`.

## 7. Functions

The only function-declaration keyword is `sig` (short for signature).

```vyron
sig add(a: Int, b: Int = 2) -> Int { return a + b }
println(add(1))
println(add(1, 5))
println(add(b = 10, a = 1))
let double = (x) => x * 2
println(double(4))
sig counter() {
  var n = 0
  return () => { n += 1
    return n }
}
let c = counter()
c()
println(c())
```

Output:

```text
3
6
11
8
2
```

Functions are first-class. Parameters may have defaults and may be passed by
name. Lambdas use `(params) => expr` or `(params) => { block }` and capture
variables by reference.

## 8. Control flow

```vyron
var k = 0
while k < 3 { k += 1 }
println(k)
do { k -= 1 } while k > 0
println(k)
if 1 > 2 { println("a") } elif 2 > 1 { println("b") } else { println("c") }
switch 2 {
  case 1: println("one")
  case 2: println("two")
  default: println("other")
}
let x = 5
println(match x {
  1 -> "one"
  4..9 -> "four to nine"
  else -> "other"
})
println(when {
  x > 3 -> "gt"
  else -> "le"
})
```

Output:

```text
3
0
b
two
four to nine
gt
```

`match` supports literal, range, type (`is T`), array and constructor patterns
with optional `if` guards. If no arm matches and there is no `else`, the VM
raises the runtime error *"no branch matched value V"*. `when`
is the guard-only form. `switch` uses `case` / `default`.

## 9. Errors

```vyron
try { throw "boom" } catch e { println("caught " + str(e)) } finally { println("finally") }
try {
  let z = 0
  println(1 / z)
} catch e { println(str(e)) }
defer println("runs last")
println("body")
```

Output:

```text
caught RuntimeException: boom
finally
ArithmeticException: Division by zero.
body
runs last
```

`throw` raises any value. `catch e` binds it; `finally` always runs. `defer`
schedules a statement to run when the enclosing function (or the program) exits. Runtime failures
such as division by zero are catchable exceptions.

## 10. Classes, interfaces, enums

```vyron
interface Speaker { sig say() -> String }
class Animal implements Speaker {
  public var name: String = ""
  init(name: String) { this.name = name }
  public override sig say() -> String { return this.name + " makes a sound" }
}
class Dog extends Animal {
  init(name: String) { super(name) }
  public override sig say() -> String { return this.name + " barks" }
}
let d = Dog("Rex")
println(d.say())
println(d is Animal)
println(d is Speaker)
enum Color { Red, Green }
println(Color.Red)
println(Color.Red == Color.Red)
```

Output:

```text
Rex barks
true
true
Color.Red
true
```

- Calling a class constructs an instance: `Dog("Rex")`. The explicit `new Dog("Rex")` form remains supported for compatibility.
- `init` is the constructor; `super(...)` calls the parent constructor.
- A method that overrides an inherited or interface method **must** be marked
  `override`.
- `sealed` classes must declare their permitted subclasses with `permits`.
- Big integers: 

```vyron
let big = 12345678901234567890123n
println(big + 1n)
println(big * 10n)
```

Output:

```text
12345678901234567890124
123456789012345678901230
```

### 10.1 Operator overloading (0.9.9-beta.1)

A class teaches Vyron an operator with `operator sig`, by name or by symbol:

```vyron
class V {
  public var x: Int = 0
  init(x: Int) { this.x = x }
  public operator sig plus(o: V) -> V { return V(this.x + o.x) }
  public operator sig -() -> V { return V(0 - this.x) }
}
```

| Operator | Name | Operator | Name |
|---|---|---|---|
| `+ - * /` | `plus minus times div` | `& \| ^` | `and or xor` |
| `%` | `mod` / `rem` | `<< >> >>>` | `shl shr ushr` |
| `//` | `floorDiv` | `** ` | `pow` |
| `== !=` | `eq neq` | `< <= > >=` | `lt lte gt gte` |
| `??` | `elvis` | `in` | `contains` |
| unary `- + ! ~` | `neg pos not inv` | `a[i]` | `get` / `set` |

Inherited operators work. The legacy `op_add`-style method names remain valid.

### 10.2 Qualified type tests and reserved constants

`value is module.Type` is accepted. Vyron's own constants: `__name` (module
name, `main` for the entry script), `__main` (true in the entry script),
`__file`, `__dir`, `__line`, `__class`, `__version`. `current()` returns the
enclosing class name, otherwise the module name.


### 10.2 Interface default methods (0.9.9-beta.2)

An interface method that has a body is a *default method*. Implementing classes
inherit it and need not override it; a class may still provide its own version
with `override`. Methods without a body remain abstract contracts. See
`examples/interface_default.vy` and `tests/spec/interface_default.vy`.

## 11. Capabilities

A program may declare the capabilities it needs in its header, and the VM
enforces them. Without declarations or explicit grants, execution is deny-by-
default. Full reference: `docs/CAPABILITIES.md`.

```text
#! requires fs.read:./data net:api.example.com:443
```

| Capability | Grants |
|---|---|
| `fs.read[:PATH]` | read files and directories under PATH |
| `fs.write[:PATH]` | create, change, delete files under PATH |
| `fs[:PATH]` | both of the above |
| `net[:HOST[:PORT]]` | sockets/HTTP to HOST (`*.example.com` allowed) |
| `env[:NAME]` | read environment variable NAME |
| `env.write[:NAME]` | set or unset NAME |
| `proc[:PROGRAM]` | start, inspect, signal processes |
| `ffi` | load native libraries and make raw foreign calls |
| `all` | everything |

Modes: **sandbox** (the default: deny by default), **declared** (the program
or runner explicitly requested capabilities; only those grants are active).
`--allow=all` is an explicit full-access opt-in. Deny rules always override
allow rules. A denied operation throws a catchable runtime error.

```vyron
import capabilities
println(capabilities.mode())
println(capabilities.has("fs.read", "./data"))
```

Output:

```text
sandbox
false
```

## 12. Modules and the standard library

`import name` loads a module. The standard library ships in
`share/vyron/<version>/std/modules`. Modules include `json`, `math`, `fs`,
`file`, `net`, `curl`, `http`, `process`, `system`, `thread`, `sync`, `time`,
`regex`, `crypto`, `base64`, `hex`, `uuid`, `url`, `zlib`, `csv`, `log`,
`sqlite`, `terminal`, `unittest`, `testing` and `capabilities`.

```vyron
import json
import math
println(json.stringify({"a": [1, 2]}))
println(json.parse("{\"a\": 5}")["a"])
println(math.PI > 3)
```

Output:

```text
{"a":[1,2]}
5
true
```

## 13. Concurrency

`thread.spawn("function_name", [args])` runs a top-level function on a new
thread and `thread.join(t)` returns its result. Threads never share mutable
data by accident: share frozen (`let`) values, or use `sync` (`Atomic`,
`Mutex`, `Channel`).

```vyron
import thread
sig work(n) { return n * 2 }
let t = thread.spawn("work", [21])
println(thread.join(t))
```

Output:

```text
42
```

## 14. The `.vyc` bytecode format

All multi-byte integers are **big-endian**, so a `.vyc` has identical bytes on
every host.

| Offset | Size | Field |
|---|---|---|
| 0 | 4 | magic `VYC0` |
| 4 | 2 | format version (11 in this release; readers accept 3 through 11) |
| 6 | 2 | bytecode ABI version (3; readers accept 1 through 3) |
| 8 | 8 | payload length |
| 16 | 8 | payload checksum (corruption detection, **not** authentication) |
| 24 | n | payload: source file name, constants, code, line/column maps, functions, modules, exports, file ranges and, from format 11, the declared capability list |

`vyronc info file.vyc` prints the format, ABI and declared permissions.
A `.vyc` is **not** a security boundary by itself: run untrusted bytecode with
`--sandbox`.

## 15. Execution model

The VVM is a stack-based bytecode interpreter. The KyronJIT compiles hot loops
and functions to native code for supported hosts and falls back to the
interpreter (deoptimisation) when its assumptions fail. `--no-jit` disables it;
`--sandbox` disables it automatically so that every native call can be
attributed to the interpreter's call frames.

## 16. Resource limits

`--max-time <seconds>` stops the program (exit status 124) after that much
wall-clock time and applies a CPU-time ceiling. `--max-memory <MiB>` limits the
process address space; a program that exceeds it fails with an out-of-memory
runtime error. Both are enforced by the operating system or a watchdog on POSIX
hosts and are rejected on hosts that cannot honour them.

## 17. Command-line contract

| Flag | Meaning |
|---|---|
| `--sandbox` | deny every capability unless granted |
| `--no-sandbox` | disable the sandbox: unrestricted, trusted code only (`VYRON_SANDBOX=0`) |
| `--allow <cap>` | grant one capability, repeatable |
| `--allow-declared` | also grant what the program declares (a declaration never grants itself) |
| `--strict` | a program with no declaration gets no capabilities |
| `--max-time <s>`, `--max-memory <MiB>` | resource limits |
| `vyron perms <file>` | show the declared capabilities of a `.vy` or `.vyc` |

Exit status: 0 success, 1 compile or runtime failure, 2 usage error, 124 time
limit exceeded, 70 internal error, 130 interrupted.

## 18. Conformance

An implementation conforms if it runs every example in this specification and
produces the captured output, rejects the reserved words listed in section 2,
reads format versions 3 through 11, and enforces the capability rules of
section 11. Run `sh tests/spec/run_spec.sh` and `sh tests/capabilities/run.sh`.
