#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/build-scripts/env.sh"
WORK="$ROOT/build-scripts/work"
mkdir -p "$WORK"
cd "$WORK"
if [ ! -d pcre2 ]; then
  git clone --depth=1 --branch pcre2-10.44 https://github.com/PCRE2Project/pcre2.git
fi
cd pcre2
cmake -S . -B build-android -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_ROOT/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-$API \
  -DCMAKE_INSTALL_PREFIX="$WORK/pcre2-install" \
  -DPCRE2_BUILD_PCRE2_8=ON -DPCRE2_BUILD_TESTS=OFF -DPCRE2_BUILD_PCRE2GREP=OFF \
  -DBUILD_SHARED_LIBS=OFF -DPCRE2_SUPPORT_JIT=OFF >/dev/null
cmake --build build-android -j$(nproc) >/dev/null
cmake --install build-android >/dev/null
echo "pcre2 installed to $WORK/pcre2-install"
