# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package command

# High-level command execution helpers.
#
# Prefer run/spawn/capture with an executable and argument vector. The shell
# helpers intentionally pass a command string to the operating-system shell;
# callers must not concatenate untrusted input into that string.

import System
import process

# Execute a program and wait for its exit code.
public sig run(program: String, arguments: String[] = []) -> Int {
  return process.run(program, arguments)
}

# Start a program asynchronously and return its process id/handle.
public sig spawn(program: String, arguments: String[] = []) -> Int {
  return process.spawn(program, arguments)
}

# Execute a program and capture stdout, stderr and its exit status.
# The result contains: returncode, stdout, stderr, timed_out.
public sig capture(program: String, arguments: String[] = [], input: String = "", timeout_ms: Int = 0) -> Any {
  return process.run_capture(program, arguments, input, timeout_ms)
}

# Run a command string through the platform shell and wait for its exit code.
public sig shell_run(command_line: String) -> Int {
  if System.platform() == "windows" {
    return process.run("cmd.exe", ["/C", command_line])
  }
  return process.run("/bin/sh", ["-c", command_line])
}

# Start a command string through the platform shell without waiting for it.
public sig shell_spawn(command_line: String) -> Int {
  if System.platform() == "windows" {
    return process.spawn("cmd.exe", ["/C", command_line])
  }
  return process.spawn("/bin/sh", ["-c", command_line])
}

# Run a command string through the platform shell and capture its output.
public sig shell_capture(command_line: String, input: String = "", timeout_ms: Int = 0) -> Any {
  if System.platform() == "windows" {
    return process.run_capture("cmd.exe", ["/C", command_line], input, timeout_ms)
  }
  return process.run_capture("/bin/sh", ["-c", command_line], input, timeout_ms)
}
