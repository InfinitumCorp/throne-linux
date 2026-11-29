#!/bin/bash
# Build a THRONE][LINUX live ISO inside a privileged Debian 13 container.
#
#   scripts/build-in-docker.sh console|desktop
#
# Needs Docker on a Linux host (live-build has to mount /proc and create
# device nodes inside the image chroot, hence --privileged). Output lands in
# ./out next to the repository.
set -euo pipefail

FLAVOUR=${1:?usage: $0 console|desktop}
SRC=$(cd "$(dirname "$0")/.." && pwd)
IMAGE=${THRONE_BUILD_IMAGE:-debian:trixie}

SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(git -C "$SRC" log -1 --format=%ct)}
COMMIT=$(git -C "$SRC" rev-parse --short=12 HEAD)
THRONE_VERSION=${THRONE_VERSION:-0.1.0-dev+$COMMIT}

docker pull -q "$IMAGE"
docker image inspect --format '{{index .RepoDigests 0}}' "$IMAGE" | tee "$SRC/build-image.digest"

docker run --rm --privileged \
	-e SOURCE_DATE_EPOCH="$SOURCE_DATE_EPOCH" \
	-e THRONE_VERSION="$THRONE_VERSION" \
	-e THRONE_COMMIT="$COMMIT" \
	-e THRONE_MIRROR="${THRONE_MIRROR:-}" \
	-e THRONE_SECURITY_MIRROR="${THRONE_SECURITY_MIRROR:-}" \
	-e THRONE_WORK=/work \
	-e HOST_UID="$(id -u)" \
	-e HOST_GID="$(id -g)" \
	-e THRONE_OUT=/src/out \
	-e DEBIAN_FRONTEND=noninteractive \
	-v "$SRC:/src" \
	-v "$SRC/build:/work" \
	"$IMAGE" \
	bash -euo pipefail -c '
		apt-get update -qq
		apt-get install -y -qq live-build >/dev/null
		dpkg-query -W live-build debootstrap
		export THRONE_MIRROR=${THRONE_MIRROR:-http://deb.debian.org/debian/}
		export THRONE_SECURITY_MIRROR=${THRONE_SECURITY_MIRROR:-http://security.debian.org/debian-security/}
		/src/scripts/build-live.sh "$0"
		chown -R "$HOST_UID:$HOST_GID" /src/out
	' "$FLAVOUR"

cp "$SRC/build-image.digest" "$SRC/out/throne-linux-live-$FLAVOUR-amd64.build-image"
