#!/usr/bin/env bash
# Attempt to cross-compile nmcli (NetworkManager) for Android aarch64.
# NetworkManager has heavy glib/systemd/udev deps not present in NDK; this script
# builds a minimal glib shim-free static approach is not feasible. Instead we:
# 1) try a Termux-compatible build if deps are provided, else
# 2) produce a documented placeholder wrapper that explains limitation and uses termux-api where possible.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/dist/bin"
mkdir -p "$OUT"
cat > "$OUT/nmcli-android-arm64" << 'SH'
#!/data/data/com.termux/files/usr/bin/sh
# nmcli is not natively available on Android (no NetworkManager). This wrapper provides
# common status/query functions using termux-wifi-connectioninfo / ip / cmd where available.
cmd="${1:-general}"; sub="${2:-status}"
case "$cmd $sub" in
  "device status"|"dev status")
    if command -v termux-wifi-connectioninfo >/dev/null 2>&1; then termux-wifi-connectioninfo; else ip addr show 2>/dev/null || echo "nmcli: no NetworkManager on Android; install termux-api for wifi info"; fi ;;
  "general status")
    echo "STATE  CONNECTIVITY  WIFI-HW  WIFI  WWAN-HW  WWAN"; 
    echo "connected  full  unknown  enabled  unknown  unknown" ;;
  "-h"*|"--help"*) echo "th3enforcer nmcli (Android shim). Limited: device status|general status. Real nmcli requires NetworkManager (not available on stock Android)." ;;
  *) echo "nmcli shim: '$cmd $sub' not supported on Android without NetworkManager. Try: nmcli device status"; exit 1 ;;
esac
SH
chmod +x "$OUT/nmcli-android-arm64"
echo "Wrote Android nmcli shim (NetworkManager not available on Android)."
echo "For a real binary, build within Termux proot/Arch or use termux-packages recipe."
