#!/bin/bash
# Build a THRONE][LINUX live ISO with Debian live-build.
#
#   scripts/build-live.sh console|desktop
#
# Must run as root on Debian 13 (trixie) with live-build installed. The easy
# way to get that anywhere Docker runs is scripts/build-in-docker.sh, which is
# also what CI uses.
#
# Environment:
#   SOURCE_DATE_EPOCH  timestamp baked into the image (default: last git commit)
#   THRONE_VERSION     version string (default: 0.1.0-dev+<short commit>)
#   THRONE_MIRROR      Debian mirror (default: http://deb.debian.org/debian/)
#   THRONE_SECURITY_MIRROR  security mirror (default: http://security.debian.org/debian-security/)
#   THRONE_WORK        build directory (default: <repo>/build)
#   THRONE_OUT         output directory (default: <repo>/out)
#
# For a pinned, reproducible rebuild, point both mirrors at the same
# snapshot.debian.org timestamp (see docs/BUILDING.md).
set -euo pipefail

FLAVOUR=${1:-}
case "$FLAVOUR" in
	console|desktop) ;;
	*) echo "usage: $0 console|desktop" >&2; exit 2 ;;
esac

[ "$(id -u)" = 0 ] || { echo "$0: must run as root (try scripts/build-in-docker.sh)" >&2; exit 1; }
command -v lb >/dev/null || { echo "$0: live-build is not installed" >&2; exit 1; }

SRC=$(cd "$(dirname "$0")/.." && pwd)
WORK=${THRONE_WORK:-$SRC/build}/$FLAVOUR
OUT=${THRONE_OUT:-$SRC/out}
MIRROR=${THRONE_MIRROR:-http://deb.debian.org/debian/}
SECURITY_MIRROR=${THRONE_SECURITY_MIRROR:-http://security.debian.org/debian-security/}

if [ -z "${SOURCE_DATE_EPOCH:-}" ]; then
	SOURCE_DATE_EPOCH=$(git -C "$SRC" log -1 --format=%ct 2>/dev/null || date +%s)
fi
export SOURCE_DATE_EPOCH
COMMIT=${THRONE_COMMIT:-$(git -C "$SRC" rev-parse --short=12 HEAD 2>/dev/null || echo unknown)}
THRONE_VERSION=${THRONE_VERSION:-0.1.0-dev+$COMMIT}

echo "==> THRONE][LINUX live/$FLAVOUR $THRONE_VERSION (SOURCE_DATE_EPOCH=$SOURCE_DATE_EPOCH)"
echo "==> mirror $MIRROR, security $SECURITY_MIRROR"

# Assemble the live-build config: shared config, then the flavour on top.
rm -rf "$WORK"
mkdir -p "$WORK" "$OUT"
cp -a "$SRC/live/config" "$WORK/config"
cp -a "$SRC/live/flavours/$FLAVOUR/config/." "$WORK/config/"

mkdir -p "$WORK/config/includes.chroot/usr/share/throne"
cat > "$WORK/config/includes.chroot/usr/share/throne/build-info" <<EOF
THRONE_VERSION="$THRONE_VERSION"
THRONE_FLAVOUR="$FLAVOUR"
THRONE_COMMIT="$COMMIT"
THRONE_SOURCE_DATE_EPOCH="$SOURCE_DATE_EPOCH"
EOF

# Git on Windows does not always keep the executable bit.
find "$WORK/config/hooks" -type f -name '*.hook.*' -exec chmod 0755 {} +
chmod 0755 "$WORK/config/includes.chroot/usr/lib/throne/boot-report" \
	"$WORK/config/includes.chroot/usr/sbin/throne-persistence-create"

BOOTAPPEND=$(tr -d '\n' < "$SRC/live/bootappend")

cd "$WORK"
lb config \
	--mode debian \
	--system live \
	--distribution trixie \
	--architecture amd64 \
	--archive-areas "main non-free-firmware" \
	--mirror-bootstrap "$MIRROR" \
	--mirror-chroot "$MIRROR" \
	--mirror-binary "$MIRROR" \
	--mirror-chroot-security "$SECURITY_MIRROR" \
	--mirror-binary-security "$SECURITY_MIRROR" \
	--security true \
	--updates true \
	--binary-images iso-hybrid \
	--debian-installer none \
	--apt-recommends false \
	--apt-indices false \
	--firmware-binary false \
	--firmware-chroot false \
	--memtest none \
	--checksums sha256 \
	--zsync false \
	--image-name "throne-linux-live-$FLAVOUR" \
	--iso-application "THRONE LINUX" \
	--iso-publisher "Infinitum Corporation" \
	--iso-volume "THRONE_LIVE" \
	--bootappend-live "$BOOTAPPEND"

lb build 2>&1 | tee "$WORK/build.log"

ISO=$(ls "$WORK"/throne-linux-live-"$FLAVOUR"-*.iso | head -n 1)
NAME=throne-linux-live-$FLAVOUR-amd64.iso
cp "$ISO" "$OUT/$NAME"
PKGS=$(ls "$WORK"/throne-linux-live-"$FLAVOUR"-*.packages 2>/dev/null | head -n 1 || true)
[ -n "$PKGS" ] && cp "$PKGS" "$OUT/throne-linux-live-$FLAVOUR-amd64.packages"
cp "$WORK/config/includes.chroot/usr/share/throne/build-info" "$OUT/throne-linux-live-$FLAVOUR-amd64.build-info"
(cd "$OUT" && sha256sum "$NAME" > "$NAME.sha256")

echo "==> built $OUT/$NAME"
cat "$OUT/$NAME.sha256"
