# Building THRONE][LINUX

## Live ISO

Requirements: a Linux machine with Docker (the build needs a privileged container), about 15 GB free disk space and a network connection.

```sh
scripts/build-in-docker.sh console   # or: desktop
ls out/
```

Output in `out/`:

| File | What it is |
|---|---|
| `throne-linux-live-<flavour>-amd64.iso` | Hybrid ISO: write to a USB stick, burn, or boot in a VM |
| `….iso.sha256` | Checksum |
| `….packages` | Every package and version in the image |
| `….build-info` | Version, flavour, commit, `SOURCE_DATE_EPOCH` |
| `….build-image` | Digest of the `debian:trixie` build container |

On a Debian 13 machine you can skip Docker: `sudo apt install live-build` and run `sudo scripts/build-live.sh console`.

### Pinned (snapshot) build

To rebuild from a fixed point in time, point both mirrors at the same snapshot.debian.org timestamp:

```sh
TS=20261129T000000Z
THRONE_MIRROR=http://snapshot.debian.org/archive/debian/$TS/ \
THRONE_SECURITY_MIRROR=http://snapshot.debian.org/archive/debian-security/$TS/ \
scripts/build-in-docker.sh console
```

snapshot.debian.org is slow and rate-limited, so this is not the CI default yet.

## Boot test

```sh
sudo apt install qemu-system-x86 xorriso socat
scripts/test-boot-qemu.sh out/throne-linux-live-console-amd64.iso results
```

The script boots the ISO's own kernel, initrd and root filesystem with `throne.ci=1`. The image's `throne-boot-report.service` then checks that the root filesystem is in RAM, swap is off, the Tor-only firewall is loaded, Tor is running and, for the desktop flavour, that GDM and GNOME Shell are up. It prints `THRONE-BOOT-OK` or `THRONE-BOOT-FAIL` to `results/serial.log`, the script saves a screenshot to `results/screen.png`, and the VM powers off.

Normal boots (without `throne.ci=1`) skip the self-check.

## Writing to a USB stick

```sh
sudo dd if=out/throne-linux-live-desktop-amd64.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

Replace `/dev/sdX` with the USB stick, not a partition and not your internal disk. On Windows, use an image writer such as Rufus in DD mode.

## Using persistence (experimental)

1. Create an empty partition (in the free space on the stick, or on a second stick).
2. Boot the live system and, as root, run `throne-persistence-create /dev/sdX3`.
3. At the boot menu, edit the entry and add `persistence persistence-encryption=luks`.

Only `/home` is kept. Booting without those words is fully amnesic.
