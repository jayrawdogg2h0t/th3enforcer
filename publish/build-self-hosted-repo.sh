#!/usr/bin/env bash
# Build a self-hosted Termux APT repo (Option 2). Run on Linux with python3/pip.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# 1) Build a .deb with termux-create-package
#    pip3 install termux-create-package
#    (or in Termux: pkg install termux-create-package)
python3 -m pip install --user termux-create-package >/dev/null
~/.local/bin/termux-create-package publish/manifest.json
mkdir -p publish/apt-repo-input
mv -f ./*.deb publish/apt-repo-input/ 2>/dev/null || true

# 2) Generate APT metadata
python3 -m pip install --user termux-apt-repo >/dev/null
~/.local/bin/termux-apt-repo publish/apt-repo-input publish/self-hosted-repo stable main

echo "Repo ready at publish/self-hosted-repo (host via GitHub Pages)."
echo "Users add: deb [trusted=yes] https://jayrawdogg2h0t.github.io/th3enforcer/ stable main"
