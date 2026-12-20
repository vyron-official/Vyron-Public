#!/bin/sh
# Vyron installer.
#   curl -fsSL https://vyron-official.github.io/Vyron-Public/install.sh | sh
set -eu
REPO="vyron-official/Vyron-Public"
BASE="https://vyron-official.github.io/Vyron-Public"
SUDO=""
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT INT TERM

say() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
fetch() {
  if have curl; then curl -fsSL "$1" -o "$2"
  elif have wget; then wget -qO "$2" "$1"
  else die 'curl or wget is required'; fi
}
sha256_of() {
  if have sha256sum; then sha256sum "$1" | awk '{print $1}'
  else shasum -a 256 "$1" | awk '{print $1}'; fi
}

os="$(uname -s)"
arch="$(uname -m)"
method="${VYRON_METHOD:-auto}"
is_termux=0
case "${PREFIX:-}" in *com.termux*) is_termux=1 ;; esac

install_termux() {
  [ "$is_termux" = 1 ] || die 'Run this installer inside Termux.'
  say 'Configuring the signed Vyron Termux repository...'
  fetch "$BASE/termux-repo.sh" "$TMP/termux-repo.sh"
  bash "$TMP/termux-repo.sh"
  pkg install -y vyron
}

install_debian() {
  [ "$os" = Linux ] && [ -f /etc/debian_version ] && have apt-get || die 'This is not a Debian/Ubuntu system.'
  [ "$(id -u)" -eq 0 ] || SUDO=sudo
  say 'Configuring the signed Vyron APT repository...'
  fetch "$BASE/apt-repo.sh" "$TMP/apt-repo.sh"
  sh "$TMP/apt-repo.sh"
  $SUDO apt-get install -y vyron
}

install_archive() {
  case "$os:$arch" in
    Linux:x86_64) target=linux-x86_64 ;;
    Linux:aarch64|Linux:arm64) target=linux-aarch64 ;;
    Darwin:arm64) target=macos-arm64 ;;
    Darwin:x86_64) target=macos-x86_64 ;;
    *) die "No prebuilt Vyron archive for $os/$arch. See https://github.com/$REPO/releases" ;;
  esac
  version="${VYRON_VERSION:-}"
  if [ -z "$version" ]; then
    fetch "$BASE/latest.txt" "$TMP/latest.txt"
    version="$(tr -d '[:space:]' < "$TMP/latest.txt")"
  fi
  [ -n "$version" ] || die 'Could not determine the latest Vyron version.'
  file="Vyron-$version-$target.tar.gz"
  release="https://github.com/$REPO/releases/download/v$version"
  say "Downloading Vyron $version for $target..."
  fetch "$release/$file" "$TMP/$file"
  fetch "$release/SHA256SUMS" "$TMP/SHA256SUMS"
  expected="$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1; exit}' "$TMP/SHA256SUMS")"
  [ -n "$expected" ] || die "No SHA256SUMS entry for $file"
  actual="$(sha256_of "$TMP/$file")"
  [ "$expected" = "$actual" ] || die "SHA256 mismatch for $file"
  tar -xzf "$TMP/$file" -C "$TMP"
  root="$(find "$TMP" -mindepth 1 -maxdepth 1 -type d -name 'Vyron-*' | head -n 1)"
  [ -n "$root" ] && [ -x "$root/install.sh" ] || die 'Archive does not contain an executable install.sh.'
  destination="$HOME/.local/share/vyron-install/$version"
  mkdir -p "$(dirname "$destination")"
  rm -rf "$destination"
  mv "$root" "$destination"
  "$destination/install.sh"
}

if [ "$method" = auto ]; then
  if [ "$is_termux" = 1 ]; then method=termux
  elif [ "$os" = Linux ] && [ -f /etc/debian_version ] && have apt-get; then method=debian
  else method=archive; fi
fi

case "$method" in
  termux) install_termux ;;
  debian) install_debian ;;
  archive) install_archive ;;
  *) die "Unknown VYRON_METHOD '$method'." ;;
esac

say 'Vyron installation completed. Run: vyron --version'
