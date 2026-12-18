# th3enforcer

Android UI app + Termux companion package for orchestrating local tooling.

## Components
- `app/` - Android app (Kotlin) with themed UI, widgets/options, task inputs, and Termux RUN_COMMAND integration.
- `native/wlanusb/` - Android USB/JNI bridge; Devourer and libusb are pinned Git submodules.
- `termux-pkg/` - Termux-side package payload (installable via script) exposing `th3enforcer` CLI/modules used by the app.
- `build-scripts/` - Cross-compile/build helpers for Termux aarch64 targets (NDK-based where applicable).
- `dist/` - Build outputs.

## Notes
- After cloning, initialize the native dependencies with `git submodule update --init -- native/wlanusb/devourer native/wlanusb/libusb`.
- Termux must be installed (F-Droid/GitHub build). The app uses `com.termux.permission.RUN_COMMAND`.
- The app discovers modules from `$PREFIX/share/th3enforcer/modules/*.json` (or `/data/data/com.termux/files/usr/share/th3enforcer/modules`).
- `$HOME/.pegilent` / `$HOME/.penligent` data (when present) is parsed into human-readable module options; if only keys/empty, the app shows the data-source status and available module types.
