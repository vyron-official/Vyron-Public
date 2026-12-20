# command

The `command` module provides high-level operating-system command execution
on top of the `process` and `System` modules.

Prefer an executable plus a `String[]` argument vector:

```vy
import command

let status = command.run("git", ["status", "--short"])
let result = command.capture("git", ["status", "--short"])
print(result.stdout)
```

For a shell expression, use `shell_run`, `shell_spawn`, or `shell_capture`:

```vy
let result = command.shell_capture("printf 'hello\\n'")
print(result.stdout)
```

Captured results contain `returncode`, `stdout`, `stderr`, and `timed_out`.
A timeout of `0` disables the timeout. A timed-out process is killed and reaped
by the underlying process provider.

Shell helpers execute `/bin/sh -c` on Unix-like platforms and `cmd.exe /C` on
Windows. Do not concatenate untrusted input into a shell command. Use the
argument-vector APIs for data that can contain user input.
