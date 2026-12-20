# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package terminal

# Terminal display operations. Coordinates are one-based.
public native sig is_terminal() -> Bool = "__vyron_builtin_terminal_is_terminal"
public native sig columns() -> Int = "__vyron_builtin_terminal_columns"
public native sig rows() -> Int = "__vyron_builtin_terminal_rows"
public native sig clear() -> Bool = "__vyron_builtin_terminal_clear"
public native sig set_cursor(row: Int, column: Int) -> Bool = "__vyron_builtin_terminal_set_cursor"
public native sig cursor_visible(visible: Bool) -> Bool = "__vyron_builtin_terminal_cursor_visible"
