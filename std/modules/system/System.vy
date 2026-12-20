# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package System

public native sig exit(code: Int) -> Void = "__vyron_builtin_system_exit"
public native sig gc() -> Int = "__vyron_builtin_system_gc"
public native sig stack_depth() -> Int = "__vyron_builtin_stack_depth"
# Runtime limits are per VM instance. Setters return the previous limit.
public native sig max_call_frames() -> Int = "__vyron_builtin_runtime_max_call_frames"
public native sig set_max_call_frames(maximum: Int) -> Int = "__vyron_builtin_runtime_set_max_call_frames"
public native sig max_stack_values() -> Int = "__vyron_builtin_runtime_max_stack_values"
public native sig set_max_stack_values(maximum: Int) -> Int = "__vyron_builtin_runtime_set_max_stack_values"
public native sig max_native_call_depth() -> Int = "__vyron_builtin_runtime_max_native_call_depth"
public native sig set_max_native_call_depth(maximum: Int) -> Int = "__vyron_builtin_runtime_set_max_native_call_depth"
public native sig stack_trace() -> String = "__vyron_builtin_stack_trace"
public native sig stack_frames() -> Any = "__vyron_builtin_stack_frames"
public native sig now_ms() -> Int = "__vyron_builtin_now_ms"
public native sig monotonic_ms() -> Int = "__vyron_builtin_monotonic_ms"
public native sig now_s() -> Int = "__vyron_builtin_now_s"
public native sig utc_offset_s() -> Int = "__vyron_builtin_utc_offset_s"
public native sig cwd() -> String = "__vyron_builtin_system_cwd"
public native sig platform() -> String = "__vyron_builtin_os_platform"
public native sig change_dir(path: String) -> Bool = "__vyron_builtin_os_change_dir"
public native sig env(name: String) -> Any = "__vyron_builtin_system_env"
public native sig has_env(name: String) -> Bool = "__vyron_builtin_system_has_env"
public native sig set_env(name: String, value: String) -> Bool = "__vyron_builtin_system_set_env"
public native sig unset_env(name: String) -> Bool = "__vyron_builtin_system_unset_env"
public native sig sleep_ms(milliseconds: Int) -> Bool = "__vyron_builtin_system_sleep_ms"

# Returns the current value or the caller-provided fallback when it is absent.
public sig get_env(name: String, fallback: Any = null) -> Any {
  let value = env(name)
  return value ?? fallback
}

# Ctrl+C / SIGINT controls. `interrupted()` polls and takes responsibility for
# the current event; use `clear_interrupt()` after handling it manually.
public native sig interrupted() -> Bool = "__vyron_builtin_system_interrupted"
public native sig clear_interrupt() -> Bool = "__vyron_builtin_system_clear_interrupt"
public native sig override_interrupt() -> Bool = "__vyron_builtin_system_override_interrupt"

# Returns the previous blocked state. Restore it after a protected section with
# `block_interrupts(previous)`. Pending Ctrl+C requests remain pollable while blocked.
public native sig block_interrupts(blocked: Bool) -> Bool = "__vyron_builtin_system_block_interrupts"

# A single-abstract-method interface. A zero-argument Vyron lambda can be
# passed directly because the VM applies the same SAM compatibility check it
# uses for ordinary interface-typed parameters.
public interface InterruptHandler {
  sig on_interrupt() -> Void
}

# Pass an InterruptHandler instance or a compatible zero-argument lambda.
# Pass null to restore the default catchable KeyboardInterrupt behavior.
# Returns the previously configured handler, or null when there was none.
public native sig set_interrupt_handler(handler: InterruptHandler?) -> InterruptHandler? = "__vyron_builtin_system_set_interrupt_handler"

