#!/data/data/com.termux/files/usr/bin/bash
# Run this INSIDE Termux on device.
set -euo pipefail
PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
SELF_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "[*] Installing th3enforcer (Termux side)..."
mkdir -p "$PREFIX/bin" "$PREFIX/lib/th3enforcer/bin" "$PREFIX/share/th3enforcer/modules" "$PREFIX/share/th3enforcer/tools"

cp -f "$SELF_DIR/bin/th3enforcer" "$PREFIX/bin/th3enforcer"
chmod 755 "$PREFIX/bin/th3enforcer"
cp -f "$SELF_DIR/bin/wlanctl" "$PREFIX/bin/wlanctl"
chmod 755 "$PREFIX/bin/wlanctl"

# modules
cp -f "$SELF_DIR"/share/th3enforcer/modules/*.json "$PREFIX/share/th3enforcer/modules/" 2>/dev/null || true

# relay CLI config
mkdir -p "$HOME/.config/wlanctl"
if [ ! -f "$HOME/.config/wlanctl/config.json" ]; then
  cp -f "$SELF_DIR/share/th3enforcer/wlanctl-config.example.json" "$HOME/.config/wlanctl/config.json"
  chmod 600 "$HOME/.config/wlanctl/config.json"
fi

# bundled tool sources (python/perl) if present
if [ -d "$SELF_DIR/share/th3enforcer/tools" ]; then
  cp -r "$SELF_DIR/share/th3enforcer/tools/." "$PREFIX/share/th3enforcer/tools/" || true
fi

# prebuilt native binaries if present
if [ -d "$SELF_DIR/lib/th3enforcer/bin" ]; then
  cp -f "$SELF_DIR"/lib/th3enforcer/bin/* "$PREFIX/lib/th3enforcer/bin/" 2>/dev/null || true
  chmod 755 "$PREFIX/lib/th3enforcer/bin/"* 2>/dev/null || true
fi

echo "[*] Ensuring runtime deps (python/perl/ssh)..."
if command -v pkg >/dev/null 2>&1; then
  pkg update -y >/dev/null 2>&1 || true
  pkg install -y python perl openssh git curl  >/dev/null 2>&1 || true
fi

echo "[*] Done. Try: th3enforcer list"
echo "[*] Relay setup: edit ~/.config/wlanctl/config.json, then run: th3enforcer run wlan-relay-status"
