# The Vyron shell

Run `vyron` with no arguments.

## Editing (0.9.9-beta.2)

- **Colouring:** Vyron Dark+ syntax colours as you type (keywords, control flow,
  types, calls, strings, numbers, comments). Disabled by `NO_COLOR` or
  `VYRON_SHELL_PLAIN=1`.
- **Auto-closing:** `(`, `[`, `{`, `"` and `'` insert their partner; typing the
  closer types over it; Backspace between an empty pair removes both. Pairing is
  skipped while a paste is streaming in.
- **Blocks:** Enter between `{` and `}` opens an indented block in the buffer
  instead of submitting; `}` on an indented line outdents one level.
- **Continuation:** unfinished statements and open delimiters continue on the
  next line with the indentation carried over.
- **Navigation:** word movement (Ctrl/Alt + arrows), smart Home/End, vertical
  movement in multi-line buffers, undo (Ctrl-_), kill/yank (Ctrl-K/U/W/Y).
- **History:** persistent history, Up/Down prefix navigation, Ctrl-R reverse
  search.

Not done: mouse selection, column/multi-cursor editing, and move-line shortcuts.
The default `vyron` PTY path is smoke-tested by `tests/shell/pty_smoke.py`;
non-interactive input does not exercise the terminal editor. Use `/help` for
interactive-shell commands and `/exit` to leave the session.
