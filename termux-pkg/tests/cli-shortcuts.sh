#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
PREFIX="$TMP_DIR/prefix"
BIN_DIR="$PREFIX/lib/th3enforcer/bin"
mkdir -p "$BIN_DIR" "$PREFIX/bin" "$PREFIX/share/th3enforcer/tools/dnsenum"

for name in aircrack-ng airmon-ng airodump-ng nmcli; do
  printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$@"' > "$BIN_DIR/$name"
  chmod 755 "$BIN_DIR/$name"
done

printf '%s\n' '#!/bin/sh' 'printf "perl:%s\n" "$@"' > "$PREFIX/bin/perl"
chmod 755 "$PREFIX/bin/perl"
: > "$PREFIX/share/th3enforcer/tools/dnsenum/dnsenum.pl"

PREFIX="$PREFIX" bash "$ROOT/termux-pkg/bin/th3enforcer" -n --version > "$TMP_DIR/nmcli"
PREFIX="$PREFIX" bash "$ROOT/termux-pkg/bin/th3enforcer" -am start wlan0 > "$TMP_DIR/airmon"
PREFIX="$PREFIX" bash "$ROOT/termux-pkg/bin/th3enforcer" -de example.test > "$TMP_DIR/dnsenum"
PREFIX="$PREFIX" bash "$ROOT/termux-pkg/bin/th3enforcer" run airodump-ng --help > "$TMP_DIR/airodump"
ln -s "$ROOT/termux-pkg/bin/th3enforcer" "$TMP_DIR/te"
PREFIX="$PREFIX" bash "$TMP_DIR/te" -a --help > "$TMP_DIR/aircrack"

grep -Fq -- '--version' "$TMP_DIR/nmcli"
grep -Fq 'start' "$TMP_DIR/airmon"
grep -Fq 'example.test' "$TMP_DIR/dnsenum"
grep -Fq -- '--help' "$TMP_DIR/airodump"
grep -Fq -- '--help' "$TMP_DIR/aircrack"

mkdir -p "$TMP_DIR/te-bin"
printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$@"' > "$TMP_DIR/te-bin/th3enforcer"
chmod 755 "$TMP_DIR/te-bin/th3enforcer"
cp "$ROOT/termux-pkg/bin/te" "$TMP_DIR/te-bin/te"
PATH="$TMP_DIR/te-bin:$PATH" bash "$TMP_DIR/te-bin/te" -n --help > "$TMP_DIR/te-wrapper"
grep -Fq -- '-n' "$TMP_DIR/te-wrapper"
grep -Fq -- '--help' "$TMP_DIR/te-wrapper"

printf 'CLI shortcut tests passed.\n'
