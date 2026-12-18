#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/build-scripts/env.sh"
WORK="$ROOT/build-scripts/work"
OUT="$ROOT/dist/bin"
mkdir -p "$WORK" "$OUT"
cd "$WORK/aircrack-ng"
autoreconf -i >/dev/null 2>&1 || true
SSL_PREFIX="$WORK/openssl-install"
PCRE2_PREFIX="$WORK/pcre2-install"
export CPPFLAGS="-I$SSL_PREFIX/include -I$PCRE2_PREFIX/include"
export LDFLAGS="-L$SSL_PREFIX/lib -L$PCRE2_PREFIX/lib"
export PKG_CONFIG_PATH="$SSL_PREFIX/lib/pkgconfig:$PCRE2_PREFIX/lib/pkgconfig"
export PCRE2_CFLAGS="-I$PCRE2_PREFIX/include"
export PCRE2_LIBS="-L$PCRE2_PREFIX/lib -lpcre2-8"
export LIBS="-lcrypto"
./configure --host=aarch64-linux-android --prefix=/data/data/com.termux/files/usr \
  --with-experimental=no --without-opt --disable-shared --enable-static \
  --with-openssl="$SSL_PREFIX" --without-sqlite3 2>&1 | tail -5 || true
make -j$(nproc) 2>&1 | tail -10 || true
find . -type f \( -name "aircrack-ng" -o -name "airodump-ng" -o -name "airdecap-ng" -o -name "packetforge-ng" -o -name "ivstools" \) -perm -111 -not -path "*/scripts/*" -not -path "*/.libs/*" -exec sh -c 'cp "$1" "'"$OUT"'"/$(basename "$1")-android-arm64"' _ {} \; 2>/dev/null || true
for f in "$OUT"/*-android-arm64; do [ -f "$f" ] && $STRIP "$f" 2>/dev/null || true; done
echo "Collected:"; ls -lh "$OUT"/*android-arm64 2>/dev/null | grep air || echo "none"
