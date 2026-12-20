# Sandbox and trust

Vyron's trust model is capability based (see `CAPABILITIES.md`):

- Every process starts in deny-by-default mode, including programs with no header.
- `#! requires ...` declares capabilities; runner grants and declarations are
  enforced before the VM begins executing user code.
- `--allow=all` is the deliberate opt-in to full host access for trusted code.
- A denied operation throws a catchable runtime error.

## User-defined sandbox rules (0.9.9-beta.2)

Write your own accept/reject rules in a policy file and load it with
`--policy`:

```
# policy.vyp
allow fs.read:./data        # aliases: accept, grant
allow net:api.example.com:443
deny  fs.write:/etc         # aliases: reject, forbid
deny  net:*.tracker.com
deny  env:SECRET_*
```

```sh
vyron --sandbox --policy policy.vyp app.vy     # deny-by-default plus your rules
vyron --policy policy.vyp app.vy               # deny by default plus policy allows/denies
vyron --deny=proc app.vy                       # one-off deny rule
```

Rules:

- One rule per line; `#` starts a comment. Specs use the same syntax as `--allow`.
- **Deny always wins** over any grant, declaration or `--allow`.
- A policy with only `deny` rules remains deny-by-default. Use `--allow=all`
  only when explicitly choosing full host access.
- `env:` and `proc:` targets accept a trailing `*` wildcard.
- A malformed rule stops the run with `file:line: message`.
- Denials report `... is denied by the sandbox policy`.
- Environment forms: `VYRON_POLICY=<file>`, `VYRON_DENY=<spec>` (newline separated).

## See what a program can touch

```sh
vyron --explain app.vy          # print every capability, then exit (nothing runs)
vyron --show-perms app.vy       # print them to stderr at startup, then run
vyron --sandbox --policy policy.vyp --explain app.vy
```

Example output:

```
Vyron explain: app.vy
  mode: declared (only what the program requires)
  can touch:
    + fs.read:./data
    + net:api.example.com:443
  never allowed (policy deny rules):
    - fs.write:/etc
  everything else: denied
```

A program with no declaration or explicit grants is reported as sandboxed.

<!-- vyron-sandbox-docs:begin -->
## Sandbox and permissions

- Vyron runs programs **sandboxed by default**: files, network, environment,
  processes and native code are denied unless granted.
- Grant what a program needs with `--allow=SPEC` (for example
  `--allow=fs.read:./data`). Run `vyron --explain program.vy` first to see
  everything a program can touch.
- A `#! requires ...` line at the top of a program is a **ceiling**: it states
  what the program needs but never grants itself access. Grant it with
  `--allow-declared`.
- `--no-sandbox` (or `VYRON_SANDBOX=0`) turns the sandbox off for code you fully
  trust. `--deny` rules still apply.
- `--strict` requires declarations: undeclared programs get nothing.
- `capabilities.mode()` reports `"sandbox"`, `"declared"` or `"open"`.

### Known limits

- Native code (`--allow=ffi`, VNI plugins, `--allow=all`) runs outside the
  sandbox and can do anything the operating system allows. Grant it only for
  code you trust. `--explain` prints a warning when it is granted.
- The sandbox has not had an independent security audit. Do not rely on it as
  the only defense against hostile code; combine it with OS-level isolation
  (a container or a separate user) for untrusted input.
- A hard link inside a granted directory that points at a file elsewhere is the
  same file. Only grant directories you control.
<!-- vyron-sandbox-docs:end -->
