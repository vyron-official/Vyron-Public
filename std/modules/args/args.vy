# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package args

# args - command-line argument parsing.
#
#   import args
#   let r = args.parse(os.arguments(), ["-o", "--out"])    # options that take a value
#   println(r["flags"])        # {verbose: true, n: 3}   (--verbose, --n=3, -v)
#   println(r["positional"])   # ["input.vy"]
#   println(args.has(r, "verbose"), args.value(r, "n", 1))
#
# Forms: --key=value, --key value (when key is in `takes_value`), --flag, -abc
# (short flags), "--" ends option parsing. Numbers in values stay Strings; use
# args.int_value / args.value with a default of the type you want.

public sig parse(argv, takes_value = []) {
  var flags = {}
  var positional = []
  var i = 0
  var rest = false
  while i < len(argv) {
    let a = str(argv[i])
    i = i + 1
    if rest || a == "-" || !a.starts_with("-") {
      positional.add(a)
    } else if a == "--" {
      rest = true
    } else if a.starts_with("--") {
      let body = a.slice(2, len(a))
      let eq = body.find("=")
      if eq >= 0 {
        flags[body.slice(0, eq)] = body.slice(eq + 1, len(body))
      } else if takes_value.contains(a) && i < len(argv) {
        flags[body] = str(argv[i])
        i = i + 1
      } else {
        flags[body] = true
      }
    } else {
      let letters = a.slice(1, len(a))
      if takes_value.contains(a) && i < len(argv) {
        flags[letters] = str(argv[i])
        i = i + 1
      } else {
        var k = 0
        while k < len(letters) {
          flags[str(letters[k])] = true
          k = k + 1
        }
      }
    }
  }
  return {"flags": flags, "positional": positional}
}

public sig has(result, name: String) -> Bool {
  return result["flags"].has(name)
}

public sig value(result, name: String, fallback) {
  return result["flags"].get(name, fallback)
}

public sig int_value(result, name: String, fallback: Int) -> Int {
  if !result["flags"].has(name) { return fallback }
  return int(str(result["flags"][name]))
}
