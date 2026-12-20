# args

Command-line argument parsing.

```
import args
```

args - command-line argument parsing.

  import args
  let r = args.parse(os.arguments(), ["-o", "--out"])    # options that take a value
  println(r["flags"])        # {verbose: true, n: 3}   (--verbose, --n=3, -v)
  println(r["positional"])   # ["input.vy"]
  println(args.has(r, "verbose"), args.value(r, "n", 1))

Forms: --key=value, --key value (when key is in `takes_value`), --flag, -abc
(short flags), "--" ends option parsing. Numbers in values stay Strings; use
args.int_value / args.value with a default of the type you want.

## Public API

- `public sig parse(argv, takes_value = [])`
- `public sig has(result, name: String) -> Bool`
- `public sig value(result, name: String, fallback)`
- `public sig int_value(result, name: String, fallback: Int) -> Int`
