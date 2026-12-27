#!/data/data/com.termux/files/usr/bin/bash
# Run this INSIDE Termux on device.
set -euo pipefail
PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
SELF_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "[*] Installing th3enforcer (Termux side)..."
mkdir -p "$PREFIX/bin" "$PREFIX/lib/th3enforcer/bin" "$PREFIX/share/th3enforcer/modules" "$PREFIX/share/th3enforcer/tools" "$PREFIX/share/th3enforcer/licenses"

cp -f "$SELF_DIR/bin/th3enforcer" "$PREFIX/bin/th3enforcer"
chmod 755 "$PREFIX/bin/th3enforcer"
cp -f "$SELF_DIR/bin/wlanctl" "$PREFIX/bin/wlanctl"
chmod 755 "$PREFIX/bin/wlanctl"

if [ -e "$PREFIX/bin/te" ] || [ -L "$PREFIX/bin/te" ]; then
  if [ "$PREFIX/bin/te" -ef "$PREFIX/bin/th3enforcer" ]; then
    :
  else
    echo "[!] Leaving existing $PREFIX/bin/te untouched; use th3enforcer instead." >&2
  fi
else
  ln -s th3enforcer "$PREFIX/bin/te"
fi

# modules
cp -f "$SELF_DIR"/share/th3enforcer/modules/*.json "$PREFIX/share/th3enforcer/modules/"
cp -f "$SELF_DIR"/share/th3enforcer/licenses/LICENSE.aircrack-ng "$PREFIX/share/th3enforcer/licenses/"

# relay CLI config
mkdir -p "$HOME/.config/wlanctl"
if [ ! -f "$HOME/.config/wlanctl/config.json" ]; then
  cp -f "$SELF_DIR/share/th3enforcer/wlanctl-config.example.json" "$HOME/.config/wlanctl/config.json"
  chmod 600 "$HOME/.config/wlanctl/config.json"
fi

# bundled tool sources (python/perl) if present
if [ -d "$SELF_DIR/share/th3enforcer/tools" ]; then
  cp -r "$SELF_DIR/share/th3enforcer/tools/." "$PREFIX/share/th3enforcer/tools/"
fi

# prebuilt native binaries if present
if [ -d "$SELF_DIR/lib/th3enforcer/bin" ]; then
  cp -f "$SELF_DIR"/lib/th3enforcer/bin/* "$PREFIX/lib/th3enforcer/bin/"
  chmod 755 "$PREFIX/lib/th3enforcer/bin/"*
fi

# Prefer a fresh local NDK build when this checkout contains one.
SUITE_BUILD_DIR="$SELF_DIR/../dist/aircrack-ng-android-arm64"
if [ -d "$SUITE_BUILD_DIR" ]; then
  find "$SUITE_BUILD_DIR" -maxdepth 1 -type f ! -name 'BUILD-INFO.txt' \
    -exec install -m 755 {} "$PREFIX/lib/th3enforcer/bin/" \;
fi

echo "[*] Ensuring runtime deps (python/perl/ssh)..."
if command -v pkg >/dev/null 2>&1; then
  pkg install -y python perl openssh git curl termux-api libc++
fi

echo "[*] Done. Try: th3enforcer list (or te -h)"
echo "[*] Relay setup: edit ~/.config/wlanctl/config.json, then run: th3enforcer run wlan-relay-status"
echo "[*] airmon-ng requires root and compatible iw/ip/ethtool/USB tools; check-kill is never run automatically."
