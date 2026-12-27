#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/build-scripts/env.sh"

SOURCE="$ROOT/build-scripts/work/aircrack-ng"
WORK="$ROOT/build-scripts/work"
OUT="${OUT_DIR:-$ROOT/dist/aircrack-ng-android-arm64}"
SSL_PREFIX="$WORK/openssl-install"
PCRE2_PREFIX="$WORK/pcre2-install"
TERMUX_PREFIX="${TERMUX_PREFIX:-/data/data/com.termux/files/usr}"
JOBS="${JOBS:-$(nproc)}"
PCAP_PREFIX="${PCAP_PREFIX:-}"
SQLITE_PREFIX="${SQLITE_PREFIX:-}"

if [[ -z "$PCAP_PREFIX" && -d "$WORK/aircrack-deps-android-arm64/libpcap" ]]; then
  PCAP_PREFIX="$WORK/aircrack-deps-android-arm64/libpcap"
fi
if [[ -z "$SQLITE_PREFIX" && -d "$WORK/aircrack-deps-android-arm64/sqlite" ]]; then
  SQLITE_PREFIX="$WORK/aircrack-deps-android-arm64/sqlite"
fi

for tool in autoreconf make cp find file grep git install mktemp nproc sed tar; do
  command -v "$tool" >/dev/null 2>&1 || {
    printf 'Required build tool not found: %s\n' "$tool" >&2
    exit 1
  }
done

[[ -d "$SOURCE" ]] || {
  printf 'Aircrack-NG source submodule is missing: %s\n' "$SOURCE" >&2
  exit 1
}
[[ -f "$SSL_PREFIX/lib/libcrypto.a" ]] || {
  printf 'Android OpenSSL build is missing: %s/lib/libcrypto.a\n' "$SSL_PREFIX" >&2
  exit 1
}
[[ -f "$PCRE2_PREFIX/lib/libpcre2-8.a" ]] || {
  printf 'Android PCRE2 build is missing: %s/lib/libpcre2-8.a\n' "$PCRE2_PREFIX" >&2
  exit 1
}
if [[ -e "$OUT" ]]; then
  printf 'Output path already exists; choose a new OUT_DIR to avoid replacing files: %s\n' "$OUT" >&2
  exit 1
fi

SOURCE_REV="$(git -C "$SOURCE" rev-parse --short=12 HEAD)"
if git -C "$SOURCE" diff --quiet HEAD; then
  SOURCE_DIRTY=no
else
  SOURCE_DIRTY=yes
fi
TMP_WORK="$(mktemp -d "${TMPDIR:-/tmp}/th3enforcer-aircrack-ng.XXXXXX")"
trap 'rm -rf "$TMP_WORK"' EXIT
SOURCE_COPY="$TMP_WORK/source"
BUILD_DIR="$TMP_WORK/build"
STAGE="$TMP_WORK/stage"
mkdir -p "$SOURCE_COPY" "$BUILD_DIR" "$STAGE"
git -C "$SOURCE" archive --format=tar HEAD | tar -xf - -C "$SOURCE_COPY"
if ! git -C "$SOURCE" diff --quiet HEAD; then
  git -C "$SOURCE" diff --binary HEAD | git -C "$SOURCE_COPY" apply --whitespace=nowarn
fi
export GITHUB_SHA="$SOURCE_REV"
sed -i "s|\"/etc/aircrack-ng/airodump-ng-oui.txt\"|\"$TERMUX_PREFIX/share/aircrack-ng/airodump-ng-oui.txt\"|" \
  "$SOURCE_COPY/src/airodump-ng/airodump-ng.c"

(
  cd "$SOURCE_COPY"
  autoreconf -fi
)

PCAP_ARGS=(
  "--with-libpcap-include=$TMP_WORK/no-pcap/include"
  "--with-libpcap-lib=$TMP_WORK/no-pcap/lib"
)
SQLITE_ARGS=(--without-sqlite3)
PKG_CONFIG_LIBDIR="$SSL_PREFIX/lib/pkgconfig:$PCRE2_PREFIX/lib/pkgconfig"
CPPFLAGS="-I$SSL_PREFIX/include -I$PCRE2_PREFIX/include"
LDFLAGS="-L$SSL_PREFIX/lib -L$PCRE2_PREFIX/lib"
OPTIONAL_FEATURES="PCAP-dependent programs and airolib-ng are disabled"

if [[ -n "$PCAP_PREFIX" ]]; then
  [[ -f "$PCAP_PREFIX/include/pcap.h" && -f "$PCAP_PREFIX/lib/libpcap.a" ]] || {
    printf 'PCAP_PREFIX must contain include/pcap.h and lib/libpcap.a: %s\n' "$PCAP_PREFIX" >&2
    exit 1
  }
  PCAP_ARGS=(
    "--with-libpcap-include=$PCAP_PREFIX/include"
    "--with-libpcap-lib=$PCAP_PREFIX/lib"
  )
  CPPFLAGS="$CPPFLAGS -I$PCAP_PREFIX/include"
  LDFLAGS="$LDFLAGS -L$PCAP_PREFIX/lib"
  PKG_CONFIG_LIBDIR="$PKG_CONFIG_LIBDIR:$PCAP_PREFIX/lib/pkgconfig"
  OPTIONAL_FEATURES="airolib-ng is disabled"
fi

if [[ -n "$SQLITE_PREFIX" ]]; then
  [[ -f "$SQLITE_PREFIX/include/sqlite3.h" && -f "$SQLITE_PREFIX/lib/libsqlite3.a" ]] || {
    printf 'SQLITE_PREFIX must contain include/sqlite3.h and lib/libsqlite3.a: %s\n' "$SQLITE_PREFIX" >&2
    exit 1
  }
  SQLITE_ARGS=("--with-sqlite3=$SQLITE_PREFIX")
  CPPFLAGS="$CPPFLAGS -I$SQLITE_PREFIX/include"
  LDFLAGS="$LDFLAGS -L$SQLITE_PREFIX/lib"
  PKG_CONFIG_LIBDIR="$PKG_CONFIG_LIBDIR:$SQLITE_PREFIX/lib/pkgconfig"
  OPTIONAL_FEATURES="PCAP-dependent programs are disabled"
fi

if [[ -n "$PCAP_PREFIX" && -n "$SQLITE_PREFIX" ]]; then
  OPTIONAL_FEATURES="all native optional targets enabled"
fi

export CPPFLAGS LDFLAGS PKG_CONFIG_LIBDIR
export PKG_CONFIG_PATH="$PKG_CONFIG_LIBDIR"
export PCRE2_CFLAGS="-I$PCRE2_PREFIX/include"
export PCRE2_LIBS="-L$PCRE2_PREFIX/lib -lpcre2-8"
if [[ -n "$SQLITE_PREFIX" ]]; then
  export LIBS="-lcrypto -lz -lm"
else
  export LIBS="-lcrypto"
fi

(
  cd "$BUILD_DIR"
  "$SOURCE_COPY/configure" \
    --host="$TARGET" \
    --prefix="$TERMUX_PREFIX" \
    --with-experimental=yes \
    --without-opt \
    --disable-shared \
    --enable-static \
    --with-openssl="$SSL_PREFIX" \
    "${PCAP_ARGS[@]}" \
    "${SQLITE_ARGS[@]}"
  make -j"$JOBS"
  make install DESTDIR="$STAGE"
)

INSTALL_ROOT="$STAGE$TERMUX_PREFIX"
EXPECTED_TARGETS=(aircrack-ng airdecap-ng packetforge-ng ivstools kstats \
  makeivs-ng airdecloak-ng wpaclean airbase-ng aireplay-ng airodump-ng \
  airserv-ng airtun-ng airmon-ng airodump-ng-oui-update airventriloquist-ng \
  buddy-ng)
if [[ -n "$PCAP_PREFIX" ]]; then
  EXPECTED_TARGETS+=(besside-ng-crawler besside-ng easside-ng tkiptun-ng wesside-ng)
fi
if [[ -n "$SQLITE_PREFIX" ]]; then
  EXPECTED_TARGETS+=(airolib-ng)
fi
for name in "${EXPECTED_TARGETS[@]}"; do
  if [[ ! -x "$INSTALL_ROOT/bin/$name" && ! -x "$INSTALL_ROOT/sbin/$name" ]]; then
    printf 'Expected Aircrack-NG target was not installed: %s\n' "$name" >&2
    exit 1
  fi
done

for script in "$INSTALL_ROOT"/bin/* "$INSTALL_ROOT"/sbin/*; do
  [[ -f "$script" ]] || continue
  if file -b "$script" | grep -q 'script'; then
    first_line="$(sed -n '1p' "$script")"
  else
    continue
  fi
  if [[ "${first_line:-}" == '#!/bin/sh' ]]; then
    sed -i "1c\\#!$TERMUX_PREFIX/bin/sh" "$script"
  fi
done

for updater in \
  "$INSTALL_ROOT/bin/airodump-ng-oui-update" \
  "$INSTALL_ROOT/sbin/airodump-ng-oui-update"; do
  if [[ -f "$updater" ]]; then
    sed -i "s|^OUI_PATH0=\"/etc/aircrack-ng\"$|OUI_PATH0=\"$TERMUX_PREFIX/share/aircrack-ng\"|" "$updater"
    sed -i \
      -e 's/if \[ -f "${OUI_DOWNLOADED}" \]; then/if [ -f "${AIRODUMP_NG_OUI}" ]; then/' \
      -e 's|mv ${AIRODUMP_NG_OUI} ${OUI}-old|mv "${AIRODUMP_NG_OUI}" "${AIRODUMP_NG_OUI}-old"|' \
      -e 's|if \[ -f "${OUI}" \]; then|if [ -f "${AIRODUMP_NG_OUI}" ]; then|' \
      "$updater"
  fi
done

mkdir -p "$OUT"
for dir in "$INSTALL_ROOT/bin" "$INSTALL_ROOT/sbin"; do
  [[ -d "$dir" ]] || continue
  while IFS= read -r -d '' executable; do
    name="$(basename "$executable")"
    destination="$OUT/$name"
    if file -b "$executable" | grep -q '^ELF '; then
      "$STRIP" --strip-unneeded "$executable"
    fi
    install -m 755 "$executable" "$destination"
  done < <(find "$dir" -maxdepth 1 -type f -perm /111 -print0)
done

cat > "$OUT/BUILD-INFO.txt" <<EOF
Aircrack-NG source revision: $SOURCE_REV
Aircrack-NG source has local modifications: $SOURCE_DIRTY
Android target: $TARGET
Android API: $API
NDK: $ANDROID_NDK_ROOT
Optional targets: $OPTIONAL_FEATURES
EOF

printf 'Built Termux executables in %s\n' "$OUT"
printf 'Aircrack-NG source revision: %s\n' "$SOURCE_REV"
printf 'Optional targets: %s\n' "$OPTIONAL_FEATURES"
find "$OUT" -maxdepth 1 -type f -printf '%f\n' | sort
