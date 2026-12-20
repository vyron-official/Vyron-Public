# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package sys

import System
import process

#Terminates the current Vyron process with the requested exit code.
public sig exit(code: Int) -> Void = System.exit(code)
#Returns Vyron associated arguments.
public const argv: String[] = _argv()
#Returns Vyron associated arguments count.
public const argc: Int = len(argv)

"""_argv gets arguments without `vyron run` or `vyron go`
returning file.vy and the rest of the argument(s). if is only vyron run file.vy it returns only [file.vy] as argument."""
private sig _argv() {
  let pargv = process.arguments()
  if !pargv[0].contains("vyron") && (pargv[1] != "run" || pargv[1] != "go") return pargv
  var argv = []
  for i in range(len(pargv)) {
    if i != 0 && i != 1 {
      argv.add(pargv[i])
    }
  }
  return argv
}

# Per-VM runtime resource limits. Each setter returns the previous value.
public sig max_call_frames() -> Int { return System.max_call_frames() }
public sig set_max_call_frames(maximum: Int) -> Int { return System.set_max_call_frames(maximum) }
public sig max_stack_values() -> Int { return System.max_stack_values() }
public sig set_max_stack_values(maximum: Int) -> Int { return System.set_max_stack_values(maximum) }
public sig max_native_call_depth() -> Int { return System.max_native_call_depth() }
public sig set_max_native_call_depth(maximum: Int) -> Int { return System.set_max_native_call_depth(maximum) }
