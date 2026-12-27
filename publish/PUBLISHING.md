# Publishing th3enforcer (Termux)

## Current status

The former `termux/termux-root-packages` repository is archived. Root packages
now live in the `root-packages/` directory of
[`termux/termux-packages`](https://github.com/termux/termux-packages/tree/master/root-packages).
At the time of this review, that repository does not contain an Aircrack-NG
package in either `packages/` or `root-packages/`.

The local recipe at
[`publish/termux-packages/root-packages/th3enforcer/build.sh`](./termux-packages/root-packages/th3enforcer/build.sh)
is a draft, not ready to submit: it copies ARM64 prebuilt binaries and does not
build the package for each supported Termux architecture from pinned sources.
An official package submission must solve that first, likely by adding or
depending on a separately maintained Aircrack-NG root package.

## Local Android AArch64 build

Build the pinned Android libpcap/SQLite dependencies, then cross-compile the
native suite. The Aircrack build outputs to
`dist/aircrack-ng-android-arm64/` without replacing the existing package
payload:

```sh
./build-scripts/build-aircrack-deps-android.sh
./build-scripts/build-aircrack-ng-android.sh
```

Set `ANDROID_NDK_ROOT` if the NDK is not at `$ANDROID_HOME/ndk/21.1.6273396`.
The dependency script downloads pinned libpcap and SQLite sources and verifies
their SHA-256 hashes. `build-aircrack-ng-android.sh` uses those prefixes by
default; `PCAP_PREFIX` and `SQLITE_PREFIX` can override them. The optional
PCAP-dependent native tools and `airolib-ng` are included when those dependency
prefixes are present; the current package payload contains these targets. The
optional Python subprojects are not installed by this NDK build. This local
AArch64 build is not a substitute for an official multi-architecture Termux
package build.

## CLI shortcuts

The Termux launcher supports `te` as a short alias when that command name is
available, and shortcuts such as `th3enforcer -n` for `nmcli`,
`th3enforcer -de` for `dnsenum`, `th3enforcer -a` for `aircrack-ng`, and
`th3enforcer -am` for `airmon-ng`. Existing `te` commands are left untouched
by the manual installer.

## Self-hosted APT repository

This remains a separate, self-hosted option; it is not an official Termux
repository. Rebuild with:

```sh
./publish/build-deb-manual.sh
./publish/build-self-hosted-repo-local.sh
# or with Termux tools:
./publish/build-self-hosted-repo.sh
```

The package layout is `$PREFIX/bin/th3enforcer`, modules under
`$PREFIX/share/th3enforcer/modules/`, and native helpers under
`$PREFIX/lib/th3enforcer/bin/`. The `nmcli` executable is an Android shim, not
NetworkManager, and monitor/injection actions still require compatible rooted
hardware and driver support. `airmon-ng check kill` can stop network services
and is never invoked automatically by the launcher. Its Android use also
requires root plus compatible `iw`, `ip`, `ethtool`, and USB inspection tools.
