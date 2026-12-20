# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package io

# Line input returns an empty String on EOF. prompt_line writes the prompt
# without a newline before reading input.
public native sig read_line() -> String = "__vyron_builtin_io_read_line"
public native sig prompt_line(prompt: String) -> String = "__vyron_builtin_io_prompt_line"

# Explicit output APIs. They flush the selected stream before returning.
public native sig write(text: String) -> Bool = "__vyron_builtin_io_write"
public native sig write_line(text: String) -> Bool = "__vyron_builtin_io_write_line"
public native sig write_error(text: String) -> Bool = "__vyron_builtin_io_write_error"
public native sig write_error_line(text: String) -> Bool = "__vyron_builtin_io_write_error_line"
public native sig flush() -> Bool = "__vyron_builtin_io_flush"
public native sig stdin_is_terminal() -> Bool = "__vyron_builtin_io_stdin_is_terminal"
public native sig stdout_is_terminal() -> Bool = "__vyron_builtin_io_stdout_is_terminal"
