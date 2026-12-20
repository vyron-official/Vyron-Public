#!/usr/bin/env bash
# Build the static site served from GitHub Pages: a flat apt repository (so that
# `pkg install vyron` / `apt install vyron` work), install.sh, install.ps1 and a
# landing page.
#
# usage: packaging/make-apt-repo.sh <debs-dir> <out-dir> <owner/repo> <tag>
# env:   APT_GPG_PRIVATE_KEY   optional armored private key; signs the repository
#        APT_GPG_PASSPHRASE    optional passphrase for that key
set -Eeuo pipefail

DEBS="${1:?debs dir}"; OUT="${2:?output dir}"; REPO="${3:?owner/repo}"; TAG="${4:?tag}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION="${TAG#v}"
OWNER="${REPO%%/*}"; NAME="${REPO##*/}"
OWNER_LC="$(printf '%s' "${OWNER}" | tr '[:upper:]' '[:lower:]')"
BASE_URL="https://${OWNER_LC}.github.io/${NAME}"

shopt -s nullglob
debs=("${DEBS}"/*.deb)
if ((${#debs[@]} == 0)); then
  echo "[ERROR] No .deb files found in ${DEBS}" >&2
  exit 1
fi

rm -rf "${OUT}"
mkdir -p "${OUT}"
cp "${debs[@]}" "${OUT}/"
cd "${OUT}"

# --- package index (flat repository) ----------------------------------------
dpkg-scanpackages -m . /dev/null >Packages 2>/dev/null
[[ -s Packages ]] || { echo "[ERROR] dpkg-scanpackages produced an empty index" >&2; exit 1; }
gzip -9kf Packages

archs="$(awk '/^Architecture:/ {print $2}' Packages | sort -u | tr '\n' ' ')"
hash_line() { # file -> " <sha256> <size> <name>"
  local f="$1" h
  if command -v sha256sum >/dev/null 2>&1; then h="$(sha256sum "$f" | cut -d' ' -f1)"
  else h="$(shasum -a 256 "$f" | cut -d' ' -f1)"; fi
  printf ' %s %s %s\n' "$h" "$(wc -c <"$f" | tr -d ' ')" "$f"
}
{
  echo "Origin: Vyron"
  echo "Label: Vyron"
  echo "Suite: stable"
  echo "Version: ${VERSION}"
  echo "Architectures: ${archs% }"
  echo "Date: $(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S UTC')"
  echo "Description: Vyron programming language packages"
  echo "SHA256:"
  hash_line Packages
  hash_line Packages.gz
} >Release

# --- optional signing -------------------------------------------------------
SIGNED=0
if [[ -n "${APT_GPG_PRIVATE_KEY:-}" ]]; then
  GNUPGHOME="$(mktemp -d)"; export GNUPGHOME; chmod 700 "${GNUPGHOME}"
  printf '%s\n' "${APT_GPG_PRIVATE_KEY}" | gpg --batch --import
  gpg_args=(--batch --yes --pinentry-mode loopback)
  if [[ -n "${APT_GPG_PASSPHRASE:-}" ]]; then
    printf '%s' "${APT_GPG_PASSPHRASE}" >"${GNUPGHOME}/pass"
    gpg_args+=(--passphrase-file "${GNUPGHOME}/pass")
  fi
  gpg "${gpg_args[@]}" --clearsign -o InRelease Release
  gpg "${gpg_args[@]}" --armor --detach-sign -o Release.gpg Release
  gpg --export >vyron.gpg
  gpg --armor --export >vyron.asc
  rm -rf "${GNUPGHOME}"
  SIGNED=1
fi

# --- installers and landing page --------------------------------------------
for f in install.sh install.ps1 uninstall.sh uninstall.ps1 index.html; do
  sed -e "s|__REPO__|${REPO}|g" -e "s|__BASE_URL__|${BASE_URL}|g" \
      -e "s|__VERSION__|${VERSION}|g" -e "s|__TAG__|${TAG}|g" \
      "${HERE}/${f}" >"${f}"
done
chmod +x install.sh
printf '%s\n' "${VERSION}" >latest.txt
touch .nojekyll

echo "[OK] Site built in ${OUT} (signed=${SIGNED}, architectures: ${archs})"
