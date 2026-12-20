# Get started with Vyron

This guide takes you from nothing to a working Vyron program in about fifteen
minutes. You will install Vyron, run your first program, learn the basics of the
language, build a small tool, test it, and run it safely with permissions.

## Contents

1. [Install Vyron](#1-install-vyron)
2. [Run your first program](#2-run-your-first-program)
3. [Learn the basics](#3-learn-the-basics)
4. [Build a small tool](#4-build-a-small-tool)
5. [Run it safely with permissions](#5-run-it-safely-with-permissions)
6. [Write tests](#6-write-tests)
7. [Take arguments from the command line](#7-take-arguments-from-the-command-line)
8. [Compile to bytecode](#8-compile-to-bytecode)
9. [Where to go next](#9-where-to-go-next)
10. [If something goes wrong](#10-if-something-goes-wrong)

---

## 1. Install Vyron

**Windows** (PowerShell)

```powershell
irm https://vyron-official.github.io/Vyron-Public/install.ps1 | iex
```

**Linux, macOS and Termux** (Android)

```sh
curl -fsSL https://vyron-official.github.io/Vyron-Public/install.sh | sh
```

Open a **new** terminal window, then check the install:

```sh
vyron --version
vyron doctor
```

`vyron --version` prints the version. `vyron doctor` checks that the native parts
of the standard library are healthy, and `vyron doctor --fix` repairs them.

## 2. Run your first program

Create a file called `hello.vy`:

```vyron
let name = "Vyron"
println("Hello, " + name + "!")
```

Run it:

```sh
vyron hello.vy
```

```text
Hello, Vyron!
```

Source files end in `.vy`. Lines starting with `#` are comments.

## 3. Learn the basics

You can put all of these in one file and run it.

### Values and variables

`let` makes a value that never changes. `var` makes one that can.

```vyron
let language = "Vyron"      # cannot change
var count = 0               # can change
count += 1
println(language + " " + str(count))
```

### Functions

Use `sig` to declare a function. `sig` is the only function-declaration keyword. Execution is deny-by-default; declare the capabilities your program needs.


Functions can have types, default values and named arguments.

```vyron
sig add(a: Int, b: Int = 2) -> Int { return a + b }

println(add(1))                # 3
println(add(b = 10, a = 1))    # 11
```

A short function can be written with `=>`:

```vyron
let double = (x) => x * 2
println(double(4))             # 8
```

### Lists and dictionaries

```vyron
var scores = [3, 1, 2]
scores.push(4)
println(scores.length())       # 4

var ages = {"ada": 36, "linus": 54}
ages["grace"] = 85
println(ages["grace"])         # 85
```

### Decisions and loops

```vyron
for i in 0..3 { println(i) }   # 0, 1, 2

var k = 0
while k < 3 { k += 1 }

if k > 5 {
  println("big")
} elif k == 3 {
  println("three")
} else {
  println("small")
}
```

`0..3` counts up to, but not including, 3.

### Matching

`match` picks a branch by value, range, type or shape:

```vyron
sig describe(v: Any) -> String {
  return match v {
    null             -> "nothing"
    1 | 2 | 3        -> "small"
    4..9             -> "single digit"
    is Int if v > 99 -> "big int"
    [head, ...tail]  -> "list of " + str(tail.length() + 1)
    else             -> "something else"
  }
}

println(describe(7))           # single digit
println(describe([1, 2, 3]))   # list of 3
```

### Classes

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

let d = new Dog("Rex")
println(d.say())               # Rex barks
```

### Errors

```vyron
try {
  let zero = 0
  println(1 / zero)
} catch e {
  println("caught: " + str(e))
} finally {
  println("done")
}
```

### Modules

Import a module from the standard library by name:

```vyron
import json

let doc = json.parse("{\"name\": \"Vyron\"}")
println(doc["name"])                  # Vyron
println(json.stringify({"ok": [1, 2]}))
```

## 4. Build a small tool

Let's count the words in a text file.

Make a folder called `data` and put a file in it named `notes.txt` with this
text:

```text
the quick brown fox
jumps over the lazy dog
```

Create `wordcount.vy`:

```vyron
#! requires fs.read:./data
import fs

sig count_words(text: String) -> Int {
  var total = 0
  for line in text.split("\n") {
    let trimmed = line.trim()
    if trimmed != "" {
      total += trimmed.split(" ").length()
    }
  }
  return total
}

let text = fs.read_text("./data/notes.txt")
println("Words: " + str(count_words(text)))
```

Run it:

```sh
vyron wordcount.vy
```

```text
Words: 9
```

The first line, `#! requires fs.read:./data`, is a permission declaration. The
next section explains it.

## 5. Run it safely with permissions

Vyron programs can say what they need. `wordcount.vy` asked to read files under
`./data`, and the VM will not let it do anything else.

See what a program asks for without running it:

```sh
vyron perms wordcount.vy
```

```text
wordcount.vy
  declares 1 capability (enforced as the ceiling):
    fs.read:./data
```

Vyron is sandboxed by default: nothing is allowed unless you grant it, and a
declaration never grants itself access. Run it with the sandbox stated explicitly:

```sh
vyron --sandbox wordcount.vy
```

This stops with a permission error that tells you what to grant. Grant it and
run again:

```sh
vyron --sandbox --allow=fs.read:./data wordcount.vy
```

```text
Words: 9
```

Use sandbox mode whenever you run code you did not write. You can also limit
time and memory:

```sh
vyron --sandbox --allow=fs.read:./data --max-time 10 --max-memory 256 wordcount.vy
```

| Capability | Meaning |
|---|---|
| `fs.read[:PATH]` | Read files under a path |
| `fs.write[:PATH]` | Create, change or delete files under a path |
| `net[:HOST[:PORT]]` | Connect or listen on the network |
| `env[:NAME]` | Read environment variables |
| `proc[:PROGRAM]` | Start processes |
| `ffi` | Load native libraries |
| `all` | Everything |

A program can also check what it was given:

```vyron
import capabilities

println(capabilities.mode())                    # declared
println(capabilities.has("fs.read", "./data"))  # true
```

## 6. Write tests

Create `tests.vy`:

```vyron
import unittest

sig square(n: Int) -> Int { return n * n }

var suite = unittest.suite("math")
suite.test("squares", () => unittest.equal(square(4), 16))
suite.test("negative", () => unittest.equal(square(-3), 9))
suite.test("division fails", () => unittest.raises(() => 1 / 0))
suite.run()
```

Run it:

```sh
vyron tests.vy
```

```text
== math ==
  ok    squares
  ok    negative
  ok    division fails
3 passed, 0 failed
```

## 7. Take arguments from the command line

Put your program's own arguments after `--`. Create `greet.vy`:

```vyron
import args
import os

# os.arguments() is [vyron, greet.vy, --, ...your arguments]
let all = os.arguments()
let r = args.parse(all.slice(3, all.length()), ["--name"])
let name = args.value(r, "name", "world")
println("Hello, " + name + "!")
```

```sh
vyron greet.vy
vyron greet.vy -- --name Ada
```

```text
Hello, world!
Hello, Ada!
```

## 8. Compile to bytecode

Compile a program once and run it on any machine that has Vyron:

```sh
vyronc compile wordcount.vy -o wordcount.vyc
vyron wordcount.vyc
```

The `.vyc` file carries its own permission declaration. Inspect it with:

```sh
vyronc info wordcount.vyc
```

## 9. Where to go next

- **Read a module guide:** [`docs/STDLIB_GUIDE.md`](docs/STDLIB_GUIDE.md) shows
  working examples for `json`, `sqlite`, `http`, `crypto`, `regex` and more.
- **Learn the full language:** [`docs/SPECIFICATION.md`](docs/SPECIFICATION.md).
- **Understand permissions:** [`docs/CAPABILITIES.md`](docs/CAPABILITIES.md).
- **Write threads safely:** use the `thread` and `sync` modules.
- **Extend Vyron in C or C++:** [`docs/SDK.md`](docs/SDK.md).
- **Study more programs:** the [`examples/`](examples/) folder.

Quick reference:

| Command | Purpose |
|---|---|
| `vyron file.vy` | Run a program |
| `vyron file.vy -- args` | Run with your own arguments |
| `vyronc compile file.vy -o file.vyc` | Compile to bytecode |
| `vyron perms file` | Show requested permissions |
| `vyron --sandbox` | Deny everything unless granted |
| `vyron --no-sandbox` | Sandbox off (trusted code only) |
| `vyron doctor --fix` | Check and repair the library |

## 10. If something goes wrong

| Problem | What to try |
|---|---|
| `vyron` is not found | Open a **new** terminal window so the updated `PATH` loads. |
| A module fails to load | Run `vyron doctor --fix`. |
| A permission error appears | Read the message. It names the capability to grant with `--allow`. |
| Something else | Run `vyron --version` and `vyron doctor`, then open an issue on [GitHub](https://github.com/vyron-official/Vyron-Public/issues) with their output. |

Welcome to Vyron.
