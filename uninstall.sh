#!/bin/sh
# curl -fsSL https://vyron-official.github.io/Vyron-Public/uninstall.sh | sh
set -eu
SUDO=""
case "${PREFIX:-}" in
  *com.termux*) etc="$PREFIX/etc" ;;
  *) etc=/etc; [ "$(id -u)" -eq 0 ] || SUDO=sudo ;;
esac
if command -v dpkg >/dev/null 2>&1 && dpkg -s vyron >/dev/null 2>&1; then
  $SUDO apt-get remove -y vyron
fi
if [ -f "$etc/apt/sources.list.d/vyron.list" ]; then
  $SUDO rm -f "$etc/apt/sources.list.d/vyron.list" "$etc/apt/keyrings/vyron.gpg"
fi
home="$HOME/.local/share/vyron-install"
bin="${PREFIX_BIN:-$HOME/.local/bin}"
for tool in vyron vyron-real vyronc vyronjit; do
  case "$(readlink "$bin/$tool" 2>/dev/null || true)" in
    "$home"/* | */vyron-*/* | */Vyron-*/*) rm -f "$bin/$tool" ;;
  esac
done
rm -rf "$home"
echo "Vyron removed. Your own .vy files were not touched."
