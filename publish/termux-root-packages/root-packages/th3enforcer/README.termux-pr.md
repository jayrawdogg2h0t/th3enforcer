# th3enforcer (termux-root-packages PR notes)

This package is intended for **termux-root-packages** (not main `termux-packages`) because it orchestrates security/audit tooling (aircrack-ng/netexec/dnsenum/dnsrecon/villain) and some functions expect elevated/network capabilities.

## PR checklist
1. Fork `termux/termux-root-packages` and create `root-packages/th3enforcer/build.sh`.
2. Verify the prefilled `TERMUX_PKG_HOMEPAGE`, `TERMUX_PKG_SRCURL`, maintainer, and source branch in `build.sh` match the repository and release you intend to submit.
3. Ensure source tarball/repo contains `termux-pkg/` payload (bin + modules + tools).
4. For official acceptance, **do not ship prebuilt binaries**. Build native components per arch inside `termux_step_make()`:
   - `nslookup`: small Go binary (CGO_ENABLED=0, GOOS=android GOARCH=arm64/arm/amd64).
   - `aircrack-ng`: build from upstream source with Termux deps (openssl, pcre2, libsqlite, etc.) using the NDK toolchain / termux-packages build infra.
   - `nmcli`: only if NetworkManager exists in Termux root repo; otherwise keep as shim or drop.
5. Python/Perl tools (dnsrecon, dnsenum, villain, netexec) should be packaged as proper Termux deps/subpackages where possible; avoid bundling third-party source blobs in the final PR.
6. Test build:
   ```sh
   ./build-package.sh -I -f th3enforcer
   ```
   (run from termux-root-packages repo root / Docker build env)
7. Open PR against `termux/termux-root-packages`.

## Why root-packages
- Bundles/launches wireless audit & network exploitation tooling.
- Some workflows require root/capabilities on-device (monitor mode, raw sockets).
