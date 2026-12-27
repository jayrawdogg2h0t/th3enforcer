#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/build-scripts/env.sh"

WORK="$ROOT/build-scripts/work"
DEPS_ROOT="$WORK/aircrack-deps-android-arm64"
LIBPCAP_VERSION=1.11.1
LIBPCAP_SHA256=ac3b1ee6c6b3a52f77d530b4b54d08f8adcb9929c2c47ac5bfd3db70e73df6da
SQLITE_VERSION=3.55.0
SQLITE_SHA256=1d9c4569215c99f8e8e1c4a8aa405a89105de45bb1ce010a6bfba9dfa74049e8
JOBS="${JOBS:-$(nproc)}"

for tool in curl sha256sum tar make nproc grep mv; do
  command -v "$tool" >/dev/null 2>&1 || {
    printf 'Required build tool not found: %s\n' "$tool" >&2
    exit 1
  }
done

if [[ -e "$DEPS_ROOT" ]]; then
  if [[ -f "$DEPS_ROOT/BUILD-INFO.txt" ]] \
    && grep -Fq "$LIBPCAP_VERSION $LIBPCAP_SHA256" "$DEPS_ROOT/BUILD-INFO.txt" \
    && grep -Fq "$SQLITE_VERSION $SQLITE_SHA256" "$DEPS_ROOT/BUILD-INFO.txt"; then
    printf 'Pinned Android dependencies already exist in %s\n' "$DEPS_ROOT"
    exit 0
  fi
  printf 'Dependency output exists but does not match this build; refusing to replace: %s\n' "$DEPS_ROOT" >&2
  exit 1
fi

mkdir -p "$WORK"
TMP_WORK="$(mktemp -d "$WORK/.aircrack-deps.XXXXXX")"
trap 'rm -rf "$TMP_WORK"' EXIT
STAGE="$TMP_WORK/stage"
mkdir -p "$STAGE/libpcap" "$STAGE/sqlite"

curl -fLsS --max-time 120 \
  "https://www.tcpdump.org/release/libpcap-$LIBPCAP_VERSION.tar.xz" \
  -o "$TMP_WORK/libpcap.tar.xz"
printf '%s  %s\n' "$LIBPCAP_SHA256" "$TMP_WORK/libpcap.tar.xz" | sha256sum -c -

curl -fLsS --max-time 120 \
  "https://www.sqlite.org/2026/sqlite-autoconf-3550000.tar.gz" \
  -o "$TMP_WORK/sqlite.tar.gz"
printf '%s  %s\n' "$SQLITE_SHA256" "$TMP_WORK/sqlite.tar.gz" | sha256sum -c -

tar -xf "$TMP_WORK/libpcap.tar.xz" -C "$TMP_WORK"
tar -xf "$TMP_WORK/sqlite.tar.gz" -C "$TMP_WORK"

(
  cd "$TMP_WORK/libpcap-$LIBPCAP_VERSION"
  ./configure \
    --host="$TARGET" \
    --prefix="$STAGE/libpcap" \
    --disable-shared \
    --with-pcap=linux \
    --without-libnl
  make -j"$JOBS"
  make install
)

(
  cd "$TMP_WORK/sqlite-autoconf-3550000"
  ./configure \
    --host="$TARGET" \
    --prefix="$STAGE/sqlite" \
    --disable-shared
  make -j"$JOBS"
  make install
)

[[ -f "$STAGE/libpcap/include/pcap.h" && -f "$STAGE/libpcap/lib/libpcap.a" ]] || {
  printf 'libpcap Android build did not install its header and static archive.\n' >&2
  exit 1
}
[[ -f "$STAGE/sqlite/include/sqlite3.h" && -f "$STAGE/sqlite/lib/libsqlite3.a" ]] || {
  printf 'SQLite Android build did not install its header and static archive.\n' >&2
  exit 1
}

cat > "$STAGE/BUILD-INFO.txt" <<EOF
Android target: $TARGET
Android API: $API
libpcap $LIBPCAP_VERSION $LIBPCAP_SHA256
SQLite $SQLITE_VERSION $SQLITE_SHA256
EOF

mv "$STAGE" "$DEPS_ROOT"
printf 'Pinned Android dependency prefixes installed in %s\n' "$DEPS_ROOT"
