# DRAFT ONLY: this recipe still copies prebuilt binaries and is not submission-ready.
TERMUX_PKG_HOMEPAGE=https://github.com/jayrawdogg2h0t/th3enforcer
TERMUX_PKG_DESCRIPTION="Android/Termux ops console companion CLI and module runner with SSH relay support"
TERMUX_PKG_LICENSE="GPL-2.0-or-later, MIT"
TERMUX_PKG_MAINTAINER="@jayrawdogg2h0t"
TERMUX_PKG_VERSION=1.0.1
TERMUX_PKG_SRCURL=git+https://github.com/jayrawdogg2h0t/th3enforcer
TERMUX_PKG_GIT_BRANCH=master
TERMUX_PKG_DEPENDS="bash, python, perl, openssh, libc++, iw, iproute2, ethtool, usbutils, wireless-tools"
TERMUX_PKG_SUGGESTS="termux-api"
TERMUX_PKG_PLATFORM_INDEPENDENT=false
TERMUX_PKG_BLACKLISTED_ARCHES="arm, i686, x86_64"
# This package ships a launcher + module definitions + bundled python/perl tool sources.
# Native binaries (aircrack-ng/nslookup) should be built per-arch in termux_step_make() for official PRs.

termux_step_make_install() {
	# launcher
	install -Dm755 "$TERMUX_PKG_SRCDIR/termux-pkg/bin/th3enforcer" "$TERMUX_PREFIX/bin/th3enforcer"
	ln -s th3enforcer "$TERMUX_PREFIX/bin/te"
	install -Dm755 "$TERMUX_PKG_SRCDIR/termux-pkg/bin/wlanctl" "$TERMUX_PREFIX/bin/wlanctl"

	# modules + relay config example
	mkdir -p "$TERMUX_PREFIX/share/th3enforcer/modules" "$TERMUX_PREFIX/share/th3enforcer/licenses"
	install -m600 "$TERMUX_PKG_SRCDIR"/termux-pkg/share/th3enforcer/modules/*.json "$TERMUX_PREFIX/share/th3enforcer/modules/"
	install -m644 "$TERMUX_PKG_SRCDIR/termux-pkg/share/th3enforcer/licenses/LICENSE.aircrack-ng" "$TERMUX_PREFIX/share/th3enforcer/licenses/"
	install -m600 "$TERMUX_PKG_SRCDIR/termux-pkg/share/th3enforcer/wlanctl-config.example.json" "$TERMUX_PREFIX/share/th3enforcer/wlanctl-config.example.json"

	# tools + optional prebuilt bins
	mkdir -p "$TERMUX_PREFIX/share/th3enforcer/tools" "$TERMUX_PREFIX/lib/th3enforcer/bin"
	if [ -d "$TERMUX_PKG_SRCDIR/termux-pkg/share/th3enforcer/tools" ]; then
		cp -r "$TERMUX_PKG_SRCDIR/termux-pkg/share/th3enforcer/tools/." "$TERMUX_PREFIX/share/th3enforcer/tools/"
	fi
	if [ -d "$TERMUX_PKG_SRCDIR/termux-pkg/lib/th3enforcer/bin" ]; then
		cp -r "$TERMUX_PKG_SRCDIR/termux-pkg/lib/th3enforcer/bin/." "$TERMUX_PREFIX/lib/th3enforcer/bin/"
	fi
}
