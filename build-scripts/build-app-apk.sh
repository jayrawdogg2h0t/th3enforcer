#!/usr/bin/env bash
# Manual APK build (no gradle dependency download needed) using SDK build-tools.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/app/app/src/main"
BUILD="$ROOT/app/build-manual"
SDK="${ANDROID_SDK_ROOT:-/home/redstar/Android/Sdk}"
BT="$SDK/build-tools/34.0.0"
PLAT="$SDK/platforms/android-34/android.jar"
AAPT2="$BT/aapt2"
D8="$BT/d8"
ZIPALIGN="$SDK/build-tools/38.0.0-rc1/zipalign"
APKSIGNER="$SDK/build-tools/38.0.0-rc1/apksigner"
KOTLINC="$(which kotlinc)"
JAVAC="$(which javac)"

rm -rf "$BUILD"
mkdir -p "$BUILD"/{gen,classes,obj,apk}

echo "[1/7] AAPT2 compile resources..."
$AAPT2 compile --dir "$APP/res" -o "$BUILD/obj/res.zip"

echo "[2/7] AAPT2 link..."
$AAPT2 link -o "$BUILD/apk/base.apk" \
  -I "$PLAT" \
  --manifest "$APP/AndroidManifest.xml" \
  --java "$BUILD/gen" \
  --auto-add-overlay \
  --min-sdk-version 24 \
  --target-sdk-version 34 \
  --version-code 1 \
  --version-name "1.0.0" \
  "$BUILD/obj/res.zip"

echo "[3/7] Compile Kotlin+Java..."
# find android deps jars? we use only framework + no androidx at runtime? wait - we used Material/AndroidX.
# For a self-contained build without gradle, we need the AARs. Simpler: switch to a pure-Android (no androidx/material) build.
echo "NOTE: This project uses AndroidX/Material deps; manual build requires AARs."
echo "Falling back to gradle build..."
exit 2
