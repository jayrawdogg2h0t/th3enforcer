#!/usr/bin/env bash
# Build self-hosted APT repo metadata using apt-ftparchive (no termux-apt-repo needed).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IN="$ROOT/publish/apt-repo-input"
OUT="$ROOT/publish/self-hosted-repo"
DIST=stable
COMP=main
ARCH=aarch64
rm -rf "$OUT"
mkdir -p "$OUT/dists/$DIST/$COMP/binary-$ARCH" "$OUT/pool/$COMP"
cp "$IN"/*.deb "$OUT/pool/$COMP/"

cd "$OUT"
apt-ftparchive packages pool/$COMP > "dists/$DIST/$COMP/binary-$ARCH/Packages"
gzip -kf "dists/$DIST/$COMP/binary-$ARCH/Packages"

cat > "dists/$DIST/Release" <<REL
Origin: th3enforcer
Label: th3enforcer
Suite: $DIST
Codename: $DIST
Architectures: $ARCH
Components: $COMP
Description: th3enforcer self-hosted Termux repo
Date: $(date -Ru)
REL

# Checksums
(
  echo "MD5Sum:"
  find dists/$DIST/$COMP -type f -printf ' %([MD5])h %s %P\n' | sed "s| dists/$DIST/||" | awk '{print " "$1" "$2" '"$COMP"'/binary-'"$ARCH"'/"$3}' 2>/dev/null || true
) >> "dists/$DIST/Release" || true
# simpler checksum block via apt-ftparchive
apt-ftparchive -o APT::FTPArchive::Release::Origin=th3enforcer \
  -o APT::FTPArchive::Release::Label=th3enforcer \
  -o APT::FTPArchive::Release::Suite=$DIST \
  -o APT::FTPArchive::Release::Codename=$DIST \
  -o APT::FTPArchive::Release::Architectures=$ARCH \
  -o APT::FTPArchive::Release::Components=$COMP \
  release "dists/$DIST" > "dists/$DIST/Release"

echo "Repo built at $OUT"
