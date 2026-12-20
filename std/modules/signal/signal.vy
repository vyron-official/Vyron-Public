# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package signal

# Signal names are portable string identifiers, not hard-coded numeric values.
# install() replaces the default OS disposition with a signal-safe pending flag.
public native sig install(name: String) -> Bool = "__vyron_builtin_signal_install"
public native sig restore(name: String) -> Bool = "__vyron_builtin_signal_restore"
public native sig pending(name: String) -> Bool = "__vyron_builtin_signal_pending"
public native sig clear(name: String) -> Bool = "__vyron_builtin_signal_clear"
public native sig override(name: String) -> Bool = "__vyron_builtin_signal_override"

# Registers a zero-argument Vyron function for a caught signal. The function
# executes at a VM safe point, never inside the OS signal handler. Pass "" to
# remove a callback while retaining manual polling support. Returns old name.
public native sig set_handler(name: String, function_name: String) -> String = "__vyron_builtin_signal_set_handler"
