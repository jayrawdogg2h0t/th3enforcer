TERMUX_PKG_HOMEPAGE=https://github.com/YOUR_GITHUB_USER/th3enforcer
TERMUX_PKG_DESCRIPTION="Android/Termux ops console companion CLI and module runner with SSH relay support"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@YOUR_GITHUB_USER"
TERMUX_PKG_VERSION=1.0.0
TERMUX_PKG_SRCURL=git+https://github.com/YOUR_GITHUB_USER/th3enforcer
TERMUX_PKG_GIT_BRANCH=main
TERMUX_PKG_DEPENDS="bash, python, perl, openssh"
TERMUX_PKG_SUGGESTS="termux-api"
TERMUX_PKG_PLATFORM_INDEPENDENT=false
# This package ships a launcher + module definitions + bundled python/perl tool sources.
# Native binaries (aircrack-ng/nslookup) should be built per-arch in termux_step_make() for official PRs.

termux_step_make_install() {
	# launcher
	install -Dm700 "$TERMUX_PKG_SRCDIR/termux-pkg/bin/th3enforcer" "$TERMUX_PREFIX/bin/th3enforcer"
	install -Dm700 "$TERMUX_PKG_SRCDIR/termux-pkg/bin/wlanctl" "$TERMUX_PREFIX/bin/wlanctl"

	# modules + relay config example
	mkdir -p "$TERMUX_PREFIX/share/th3enforcer/modules"
	install -m600 "$TERMUX_PKG_SRCDIR"/termux-pkg/share/th3enforcer/modules/*.json "$TERMUX_PREFIX/share/th3enforcer/modules/"
	install -m600 "$TERMUX_PKG_SRCDIR/termux-pkg/share/th3enforcer/wlanctl-config.example.json" "$TERMUX_PREFIX/share/th3enforcer/wlanctl-config.example.json"

	# tools + optional prebuilt bins
	mkdir -p "$TERMUX_PREFIX/share/th3enforcer/tools" "$TERMUX_PREFIX/lib/th3enforcer/bin"
	if [ -d "$TERMUX_PKG_SRCDIR/termux-pkg/share/th3enforcer/tools" ]; then
		cp -r "$TERMUX_PKG_SRCDIR/termux-pkg/share/th3enforcer/tools/." "$TERMUX_PREFIX/share/th3enforcer/tools/"
	fi
	if [ -d "$TERMUX_PKG_SRCDIR/termux-pkg/lib/th3enforcer/bin" ]; then
		cp -r "$TERMUX_PKG_SRCDIR/termux-pkg/lib/th3enforcer/bin/." "$TERMUX_PREFIX/lib/th3enforcer/bin/" || true
	fi
}
