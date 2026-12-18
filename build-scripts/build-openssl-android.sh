#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/build-scripts/env.sh"
WORK="$ROOT/build-scripts/work"
mkdir -p "$WORK"
cd "$WORK"
if [ ! -d openssl ]; then
  git clone --depth=1 --branch OpenSSL_1_1_1w https://github.com/openssl/openssl.git
fi
cd openssl
make clean || true
export ANDROID_NDK_HOME="$ANDROID_NDK_ROOT"
export PATH="$TOOLCHAIN/bin:$PATH"
./Configure android-arm64 -D__ANDROID_API__=$API --prefix="$WORK/openssl-install" no-shared no-tests
make -j$(nproc)
make install_sw
echo "OpenSSL installed to $WORK/openssl-install"
