#!/usr/bin/env bash
set -euo pipefail
BASE="https://vyron-official.github.io/Vyron-Public"
if [[ -z "${PREFIX:-}" || ! -d "$PREFIX/etc/apt" ]]; then
  echo 'Run this script inside the Termux app.' >&2; exit 1
fi
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT INT TERM
if command -v curl >/dev/null 2>&1; then curl -fsSL "$BASE/vyron.gpg" -o "$TMP/vyron.gpg"; \
elif command -v wget >/dev/null 2>&1; then wget -qO "$TMP/vyron.gpg" "$BASE/vyron.gpg"; \
else echo 'curl or wget is required' >&2; exit 1; fi
install -d -m 0755 "$PREFIX/etc/apt/keyrings" "$PREFIX/etc/apt/sources.list.d"
install -m 0644 "$TMP/vyron.gpg" "$PREFIX/etc/apt/keyrings/vyron.gpg"
printf 'deb [signed-by=%s/etc/apt/keyrings/vyron.gpg] %s/termux stable main\n' "$PREFIX" "$BASE" > "$PREFIX/etc/apt/sources.list.d/vyron.list"
pkg update
