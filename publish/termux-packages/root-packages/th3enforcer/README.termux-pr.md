# th3enforcer (Termux root-packages draft)

Root packages now live in the `root-packages/` directory of
`termux/termux-packages`; the separate `termux-root-packages` repository is
archived. This draft is not ready for submission because it still copies
prebuilt ARM64 native binaries and does not build for each Termux architecture.

## PR checklist
1. Fork `termux/termux-packages` and place package recipes under `root-packages/`.
2. Pin package sources to a release or commit; avoid a moving branch.
3. **Do not ship prebuilt binaries.** Build native components using Termux's package build infrastructure for each supported architecture.
4. Aircrack-NG is not currently available as a package in that repository. Determine whether it should be added as a separate root package and consumed as a dependency.
5. Package Python/Perl tools as proper Termux dependencies where possible; avoid bundling third-party source blobs.
6. Test from the `termux-packages` repository:
   ```sh
   ./build-package.sh -I -f th3enforcer
   ```
7. Open a PR against `termux/termux-packages`.

## Why root-packages
- Monitor-mode and raw-socket workflows require root/capabilities on-device.
- Placement in `root-packages/` does not guarantee repository acceptance; follow
  the maintainers' current security and packaging policies.
