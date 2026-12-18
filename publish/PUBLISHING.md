# Publishing th3enforcer (Termux)

Two official paths (from Termux guidance). This repo ships both.

## Option 1 — Official Termux root repo (recommended for this tool)
This tool bundles/launches security-audit tooling (aircrack-ng, netexec, dnsenum, dnsrecon, villain) and may need elevated/network capabilities, so it fits **`termux-root-packages`** (not `termux-packages`).

Prepared PR template:
- `publish/termux-root-packages/root-packages/th3enforcer/build.sh`
- `publish/termux-root-packages/root-packages/th3enforcer/README.termux-pr.md`

Steps:
1. Fork https://github.com/termux/termux-root-packages and clone on Linux.
2. Copy `publish/termux-root-packages/root-packages/th3enforcer/` into your fork as `root-packages/th3enforcer/`.
3. Verify `build.sh` points to `jayrawdogg2h0t/th3enforcer` and the correct source branch/tag before opening the PR. Update the source ref whenever you publish a new package version.
4. For official acceptance, build native bits from source per-arch in `termux_step_make()` (do NOT ship prebuilt bins): compile `aircrack-ng` against Termux deps; build `nslookup` Go helper with `GOOS=android`. Package python/perl tools via Termux deps where available.
5. Build/test: `./build-package.sh -I -f th3enforcer`
6. Open PR to `termux/termux-root-packages`. CI builds/signs `.deb` on merge.

## Option 2 — Self-hosted APT repo (GitHub Pages, fastest)
Built locally here:
- `.deb`: `publish/apt-repo-input/th3enforcer_1.0.0_all.deb`
- APT repo: `publish/self-hosted-repo/` (serve this dir via GitHub Pages)

Rebuild:
```sh
./publish/build-deb-manual.sh
./publish/build-self-hosted-repo-local.sh
# or with Termux tools: ./publish/build-self-hosted-repo.sh
```

Host:
1. Push `publish/self-hosted-repo/` contents to a GitHub repo and enable Pages.
2. Users install:
```sh
echo "deb [trusted=yes] https://jayrawdogg2h0t.github.io/th3enforcer/ stable main" > $PREFIX/etc/apt/sources.list.d/th3enforcer.list
pkg update && pkg install th3enforcer
```

## Package layout (Termux)
- `$PREFIX/bin/th3enforcer` (launcher)
- `$PREFIX/share/th3enforcer/modules/*.json` (app/CLI modules)
- `$PREFIX/lib/th3enforcer/bin/*` (native helpers: aircrack-ng suite, nslookup, nmcli shim)
- `$PREFIX/share/th3enforcer/tools/*` (bundled python/perl tool sources)

## Notes
- Depends on `bash, python, perl`; suggests `termux-api`.
- The Android app (`dist/th3enforcer-app-debug.apk`) invokes this via Termux RUN_COMMAND.
- `nmcli` is a shim on Android (no NetworkManager); `aircrack-ng` needs compatible WiFi hardware/root for monitor/injection.
