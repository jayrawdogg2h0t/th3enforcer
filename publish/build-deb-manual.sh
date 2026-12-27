#!/usr/bin/env bash
# Fallback: build a .deb without termux-create-package (uses dpkg-deb).
# NOTE: For Termux install, the package prefix is $PREFIX (/data/data/com.termux/files/usr).
# This builds a data tar with files under data/data/com.termux/files/usr/...
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PKGNAME=th3enforcer
VER=1.0.1
ARCH=aarch64
STAGE="$ROOT/publish/deb-stage"
PREFIXDIR="$STAGE/data/data/com.termux/files/usr"
rm -rf "$STAGE"
mkdir -p "$PREFIXDIR/bin" "$PREFIXDIR/share/th3enforcer/modules" "$PREFIXDIR/share/th3enforcer/tools" "$PREFIXDIR/share/th3enforcer/licenses" "$PREFIXDIR/lib/th3enforcer/bin" "$STAGE/DEBIAN"

cp "$ROOT/termux-pkg/bin/th3enforcer" "$PREFIXDIR/bin/th3enforcer"
chmod 755 "$PREFIXDIR/bin/th3enforcer"
ln -s th3enforcer "$PREFIXDIR/bin/te"
cp "$ROOT/termux-pkg/bin/wlanctl" "$PREFIXDIR/bin/wlanctl"
chmod 755 "$PREFIXDIR/bin/wlanctl"
cp "$ROOT/termux-pkg/share/th3enforcer/wlanctl-config.example.json" "$PREFIXDIR/share/th3enforcer/wlanctl-config.example.json"
cp "$ROOT"/termux-pkg/share/th3enforcer/modules/*.json "$PREFIXDIR/share/th3enforcer/modules/"
cp "$ROOT/termux-pkg/share/th3enforcer/licenses/LICENSE.aircrack-ng" "$PREFIXDIR/share/th3enforcer/licenses/"
cp -r "$ROOT"/termux-pkg/share/th3enforcer/tools/. "$PREFIXDIR/share/th3enforcer/tools/" 2>/dev/null || true
cp -r "$ROOT"/termux-pkg/lib/th3enforcer/bin/. "$PREFIXDIR/lib/th3enforcer/bin/" 2>/dev/null || true
chmod 755 "$PREFIXDIR/lib/th3enforcer/bin/"* 2>/dev/null || true

SUITE_BUILD_DIR="$ROOT/dist/aircrack-ng-android-arm64"
if [ -d "$SUITE_BUILD_DIR" ]; then
  find "$SUITE_BUILD_DIR" -maxdepth 1 -type f ! -name 'BUILD-INFO.txt' \
    -exec install -m 755 {} "$PREFIXDIR/lib/th3enforcer/bin/" \;
fi

cat > "$STAGE/DEBIAN/control" <<CTL
Package: $PKGNAME
Version: $VER
Architecture: $ARCH
Maintainer: @jayrawdogg2h0t
Homepage: https://github.com/jayrawdogg2h0t/th3enforcer
Description: th3enforcer Termux companion CLI + modules
 Runs local tool modules and SSH relay workflows via wlanctl (monitor/capture/inject/deploy/run).
Depends: bash, python, perl, openssh, libc++
Suggests: termux-api
Section: utils
Priority: optional
CTL

mkdir -p "$ROOT/publish/apt-repo-input"
dpkg-deb --build "$STAGE" "$ROOT/publish/apt-repo-input/${PKGNAME}_${VER}_${ARCH}.deb"
echo "Built .deb in publish/apt-repo-input/"
