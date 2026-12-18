#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/dist/termux-pkg"
rm -rf "$OUT"
mkdir -p "$OUT"
cp -r "$ROOT/termux-pkg/." "$OUT/"
# bundle tool sources for python/perl tools
mkdir -p "$OUT/share/th3enforcer/tools"
# dnsrecon
if [ -d /usr/share/dnsrecon ]; then
  mkdir -p "$OUT/share/th3enforcer/tools/dnsrecon"
  cp -r /usr/share/dnsrecon/. "$OUT/share/th3enforcer/tools/dnsrecon/"
fi
# dnsenum
if [ -f /usr/bin/dnsenum ]; then
  mkdir -p "$OUT/share/th3enforcer/tools/dnsenum"
  cp /usr/bin/dnsenum "$OUT/share/th3enforcer/tools/dnsenum/dnsenum.pl"
  # also copy share assets if any
  [ -d /usr/share/dnsenum ] && cp -r /usr/share/dnsenum/. "$OUT/share/th3enforcer/tools/dnsenum/" || true
fi
# villain
if [ -d /usr/share/villain ]; then
  mkdir -p "$OUT/share/th3enforcer/tools/villain"
  cp -r /usr/share/villain/. "$OUT/share/th3enforcer/tools/villain/"
elif [ -f /usr/bin/villain ]; then
  # try to resolve
  :
fi
# netexec (python package) - include a launcher note; on device prefer pip install
mkdir -p "$OUT/share/th3enforcer/tools/netexec"
cat > "$OUT/share/th3enforcer/tools/netexec/README.txt" <<'TXT'
NetExec is best installed on-device via: pip install netexec
The th3enforcer launcher will fall back to `python -m nxc` or `netexec` in PATH.
TXT

# make tarball
cd "$ROOT/dist"
tar -czf th3enforcer-termux-pkg.tar.gz -C "$OUT" .
echo "Built: $ROOT/dist/th3enforcer-termux-pkg.tar.gz"
