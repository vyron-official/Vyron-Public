#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"
mkdir -p native
# macOS rejects undefined symbols in shared objects by default; the VNI host
# symbols are resolved when the library is loaded into vyron.
EXTRA=""
[ "$(uname -s)" = "Darwin" ] && EXTRA="-undefined dynamic_lookup"
# shellcheck disable=SC2086
${CC:-cc} -std=c11 -O2 -fPIC -shared $EXTRA -Wall -Wextra -I../../include native/hello.c -o native/hello.so
echo "built sdk/vni/native/hello.so"
