# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package keyboard

# Raw mode disables line buffering, echo, and terminal signal processing for
# stdin. Always call restore() after the interactive section.
public native sig is_terminal() -> Bool = "__vyron_builtin_keyboard_is_terminal"
public native sig is_raw() -> Bool = "__vyron_builtin_keyboard_is_raw"
public native sig enable_raw() -> Bool = "__vyron_builtin_keyboard_enable_raw"
public native sig restore() -> Bool = "__vyron_builtin_keyboard_restore"

# read_key() blocks until a key is pressed. poll_key(timeout_ms) returns ""
# when no key event arrives before the timeout.
public native sig read_key() -> String = "__vyron_builtin_keyboard_read_key"
public native sig poll_key(timeout_ms: Int) -> String = "__vyron_builtin_keyboard_poll_key"

# Key handlers receive the normalized key name as their only String argument.
# Return true to consume the event, false to let read_key()/poll_key() return it.
# Exact handlers take precedence over the optional "*" catch-all handler.
public native sig set_handler(key: String, function_name: String) -> String = "__vyron_builtin_keyboard_set_handler"
public native sig remove_handler(key: String) -> Bool = "__vyron_builtin_keyboard_remove_handler"
public native sig clear_handlers() -> Int = "__vyron_builtin_keyboard_clear_handlers"
