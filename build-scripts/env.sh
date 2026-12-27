#!/usr/bin/env bash
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
export ANDROID_NDK_ROOT="${ANDROID_NDK_ROOT:-$ANDROID_SDK_ROOT/ndk/21.1.6273396}"
export API="${API:-24}"
export TARGET="${TARGET:-aarch64-linux-android}"
export NDK_HOST_TAG="${NDK_HOST_TAG:-linux-x86_64}"
export TOOLCHAIN="$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/$NDK_HOST_TAG"
export CC="$TOOLCHAIN/bin/${TARGET}${API}-clang"
export CXX="$TOOLCHAIN/bin/${TARGET}${API}-clang++"
export AR="$TOOLCHAIN/bin/llvm-ar"
export RANLIB="$TOOLCHAIN/bin/llvm-ranlib"
export STRIP="$TOOLCHAIN/bin/llvm-strip"
export SYSROOT="$TOOLCHAIN/sysroot"
export PATH="$TOOLCHAIN/bin:$PATH"

if [[ ! -x "$CC" ]]; then
  printf 'Android NDK compiler not found: %s\nSet ANDROID_NDK_ROOT to an installed NDK.\n' "$CC" >&2
  return 1 2>/dev/null || exit 1
fi
