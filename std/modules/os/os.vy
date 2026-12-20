# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package os

#
# Operating-system information and environment management for Vyron.
#
# This module provides working-directory changes, environment access, platform
# identification, and basic process metadata. It complements the process module
# with process-wide OS utilities.
#

# Process-wide operating-system information and environment management.
# Returns the current working directory.
public native sig cwd() -> String = "__vyron_builtin_system_cwd"
# Changes the current working directory to path.
public native sig change_dir(path: String) -> Bool = "__vyron_builtin_os_change_dir"
# Looks up the named environment variable using the native Any-valued result contract.
public native sig env(name: String) -> Any = "__vyron_builtin_system_env"
# Reports whether the named environment variable exists.
public native sig has_env(name: String) -> Bool = "__vyron_builtin_system_has_env"
# Sets an environment variable to the supplied string value.
public native sig set_env(name: String, value: String) -> Bool = "__vyron_builtin_system_set_env"
# Removes an environment variable from the current process environment.
public native sig unset_env(name: String) -> Bool = "__vyron_builtin_system_unset_env"
# Returns the platform identifier reported by the native implementation.
public native sig platform() -> String = "__vyron_builtin_os_platform"
# Returns the current process identifier.
public native sig process_id() -> Int = "__vyron_builtin_process_id"
# Returns the parent process identifier.
public native sig parent_process_id() -> Int = "__vyron_builtin_process_parent_id"
# Returns executable-path information from the native process API.
public native sig executable() -> Any = "__vyron_builtin_process_executable"
# Returns the current process argument vector.
public native sig arguments() -> String[] = "__vyron_builtin_process_arguments"
