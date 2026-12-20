# Vyron Capabilities

A Vyron program says what it needs; the VM makes sure it gets nothing else.

```text
#! requires fs.read:./data net:api.example.com:443
```

## The model

| Mode | When | Effect |
|---|---|---|
| sandbox | default when no explicit capabilities are requested; also `--sandbox` | deny-by-default; only `--allow` grants are active (and, with `--allow-declared`, declarations) |
| declared | the program has a `#! requires` header or the runner supplies `--allow` | only declared and explicitly allowed capabilities |

Every program starts in deny-by-default sandbox mode unless it declares
capabilities or the runner explicitly grants them. `--allow=all` is an explicit
full-host-access opt-in and must be reserved for trusted code. Denials are
catchable runtime errors that explain how to grant the requested capability.

## Capability reference

| Spec | Meaning |
|---|---|
| `fs.read[:PATH]` | read/list/stat files under PATH (any path if omitted) |
| `fs.write[:PATH]` | create/modify/delete/rename files under PATH |
| `fs[:PATH]` | `fs.read` + `fs.write` |
| `net[:HOST[:PORT]]` | connect/listen/HTTP; `*.example.com` and `*` allowed |
| `env[:NAME]` / `env.write[:NAME]` | read / set environment variables |
| `proc[:PROGRAM]` | start, inspect, signal processes (exact program string) |
| `ffi` | load native libraries. Native code cannot be confined: grant only to code you trust |
| `all` | everything |

Paths are made absolute and symlinks are resolved before comparison, so `..`
and symlink escapes do not work. Relative paths are relative to the directory
the program is started in. Reads under the standard library are always allowed.
Reading the runtime's own `VYRON_*` variables is always allowed.

## Declaring, granting, inspecting

```text
#! requires fs.read:./data, env:HOME        declaration (leading comment block)
vyron --allow=fs.read:./data app.vy         grant on the command line
vyron --sandbox --allow-declared app.vyc    trust the declaration, nothing more
vyron perms app.vyc                         show what a program asks for
vyronc info app.vyc                         format, ABI and permissions
```

Declarations compile into the `.vyc` (format 11), so one file carries its own
permission request. A declaration is a **ceiling, never a grant by itself in
sandbox mode**: the person running the program decides.

## Asking from code

```vyron
import capabilities
capabilities.mode()                    # "sandbox" | "declared" | "open"
capabilities.granted()                 # the active grants
capabilities.has("fs.read", "./data")  # Bool
capabilities.require("net", "api.example.com:443")   # throws if denied
```

## Resource limits

`--max-time <seconds>` (exit status 124) and `--max-memory <MiB>` bound a run.
Use them with the default sandbox for untrusted code.

## What enforces what

- VM builtins (files, environment, processes) are checked before they run, in
  the interpreter and the JIT.
- Native-module calls are checked too: `file.*` and `fs.*` by path, pure modules
  (`string`, `path`, `sys`, `sync`, `benchmark`) allowed, everything else needs `ffi`.
- Curated standard-library modules that use native code internally (`base64`,
  `hex`, `uuid`, `encoding`, `crypto`, `zlib`, `url`, `net`, `curl`) keep working
  in a sandbox; `net` and `curl` additionally check the host, and `curl`
  refuses non-http(s) URLs and redirects unless `net` is granted broadly.
  Calls are attributed to the nearest calling module, so user code cannot
  borrow them to reach raw native code.
- Not curated (need `ffi`, which is a trust boundary rather than a confinement
  boundary): `sqlite`, `png`, `jpeg`, `openssl`,
  `xml2`, `log` file sinks, `web` TLS and any third-party native module.

## Limits you should know

- Precompiled `.vyc` files never get standard-library-origin trust (their
  recorded file names can be forged). In a sandbox or declared mode, a `.vyc`
  that needs native code from `net`/`curl` needs `--allow=ffi`, or run it from
  source. Pure-Vyron stdlib code is unaffected.
- Limits are applied to the whole process (and therefore shared by its threads); they are not independent per task. CPU/memory limits are implemented on POSIX (setrlimit) and Windows (Job Object memory cap, wall-clock watchdog).
- Capabilities do not stop a program from burning allowed resources; use limits.
- Sandboxed programs currently run without the JIT because native-call policy
  checks require interpreter call-frame attribution. This is a performance
  limitation, not a reduction in the sandbox policy.
- Always inspect with `vyron perms` before granting.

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
