#!/bin/sh
# One command: install Vyron (if needed), the vyron-agent runner and the ready-made policies.
#   curl -fsSL https://raw.githubusercontent.com/vyron-official/Vyron-Public/main/packaging/agent-setup.sh | sh
set -eu
RAW="${VYRON_RAW:-https://raw.githubusercontent.com/vyron-official/Vyron-Public/main}"
BIN="${VYRON_BIN_DIR:-${PREFIX:-$HOME/.local}/bin}"
POL="${VYRON_POLICY_DIR:-$HOME/.local/share/vyron/policies}"
say() { printf '[vyron-agent] %s\n' "$*"; }
get() { if command -v curl >/dev/null 2>&1; then curl -fsSL "$1" -o "$2"; else wget -q "$1" -O "$2"; fi; }

if ! command -v vyron >/dev/null 2>&1; then
  say "installing Vyron..."
  T="$(mktemp)"; get "$RAW/packaging/install.sh" "$T"; sh "$T"; rm -f "$T"
fi
mkdir -p "$BIN" "$POL"
say "installing vyron-agent to $BIN"
get "$RAW/packaging/vyron-agent" "$BIN/vyron-agent"; chmod +x "$BIN/vyron-agent"
for p in strict readonly workspace web; do
  get "$RAW/policies/agent-$p.vyp" "$POL/agent-$p.vyp"
done
say "done. Try:  vyron-agent -c 'println(1 + 2)'"
case ":$PATH:" in *":$BIN:"*) ;; *) say "add $BIN to your PATH";; esac
