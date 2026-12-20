#!/usr/bin/env sh
set -eu
BASE="https://vyron-official.github.io/Vyron-Public"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT INT TERM
if [ "$(id -u)" -eq 0 ]; then SUDO=""; else
  command -v sudo >/dev/null 2>&1 || { echo 'sudo is required' >&2; exit 1; }
  SUDO=sudo
fi
if command -v curl >/dev/null 2>&1; then curl -fsSL "$BASE/vyron.gpg" -o "$TMP/vyron.gpg"; \
elif command -v wget >/dev/null 2>&1; then wget -qO "$TMP/vyron.gpg" "$BASE/vyron.gpg"; \
else echo 'curl or wget is required' >&2; exit 1; fi
$SUDO install -d -m 0755 /etc/apt/keyrings /etc/apt/sources.list.d
$SUDO install -m 0644 "$TMP/vyron.gpg" /etc/apt/keyrings/vyron.gpg
printf 'deb [signed-by=/etc/apt/keyrings/vyron.gpg] %s/debian ./\n' "$BASE" | $SUDO tee /etc/apt/sources.list.d/vyron.list >/dev/null
$SUDO apt-get update
