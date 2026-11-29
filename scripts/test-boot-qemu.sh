#!/bin/bash
# Boot a THRONE][LINUX live ISO in QEMU and wait for the in-image self-check.
#
#   scripts/test-boot-qemu.sh out/throne-linux-live-console-amd64.iso [results-dir]
#
# The kernel and initrd are taken from the ISO and booted directly with the
# image's own command line (live/bootappend) plus throne.ci=1 and a serial
# console; the root filesystem still comes from the ISO's squashfs, so this
# exercises the real live system. It does not exercise the GRUB/ISOLINUX menu.
#
# Needs: qemu-system-x86_64, xorriso, socat. Uses KVM when /dev/kvm is usable.
set -euo pipefail

ISO=${1:?usage: $0 ISO [results-dir]}
RES=${2:-results}
SRC=$(cd "$(dirname "$0")/.." && pwd)
TIMEOUT=${THRONE_BOOT_TIMEOUT:-}
mkdir -p "$RES"
RES=$(cd "$RES" && pwd)

# Find and extract the kernel and initrd from /live on the ISO.
LISTING=$(xorriso -indev "$ISO" -ls /live 2>/dev/null)
KERNEL=$(grep -oE "vmlinuz[^' ]*" <<<"$LISTING" | head -n 1)
INITRD=$(grep -oE "initrd\.img[^' ]*" <<<"$LISTING" | head -n 1)
[ -n "$KERNEL" ] && [ -n "$INITRD" ] || { echo "no kernel/initrd in /live:"; echo "$LISTING"; exit 1; }
xorriso -osirrox on -indev "$ISO" \
	-extract "/live/$KERNEL" "$RES/vmlinuz" \
	-extract "/live/$INITRD" "$RES/initrd.img" >/dev/null 2>&1
chmod u+w "$RES/vmlinuz" "$RES/initrd.img"

APPEND="$(tr -d '\n' < "$SRC/live/bootappend" | sed 's/\<quiet\>//') throne.ci=1 console=ttyS0,115200"
echo "==> kernel /live/$KERNEL"
echo "==> append $APPEND"

if [ -w /dev/kvm ]; then
	ACCEL=(-enable-kvm -cpu host)
	TIMEOUT=${TIMEOUT:-600}
	echo "==> using KVM"
else
	ACCEL=(-accel tcg -cpu max)
	TIMEOUT=${TIMEOUT:-1800}
	echo "==> KVM not available, using TCG (slow)"
fi

SERIAL=$RES/serial.log
MON=$RES/monitor.sock
: > "$SERIAL"
rm -f "$MON"

qemu-system-x86_64 "${ACCEL[@]}" \
	-m 3072 -smp 2 \
	-cdrom "$ISO" \
	-kernel "$RES/vmlinuz" -initrd "$RES/initrd.img" -append "$APPEND" \
	-vga std -display none \
	-serial "file:$SERIAL" \
	-monitor "unix:$MON,server,nowait" \
	-netdev user,id=n0 -device virtio-net-pci,netdev=n0 \
	-no-reboot &
QEMU=$!

result=timeout
for _ in $(seq 1 "$TIMEOUT"); do
	if grep -q 'THRONE-BOOT-OK' "$SERIAL"; then result=ok; break; fi
	if grep -q 'THRONE-BOOT-FAIL' "$SERIAL"; then result=fail; break; fi
	if ! kill -0 "$QEMU" 2>/dev/null; then result=exited; break; fi
	sleep 1
done

if [ "$result" = ok ] || [ "$result" = fail ]; then
	# For the desktop, bring the GNOME session's VT to the front first.
	VT=$(grep -a -oE 'THRONE-INFO session-vt=[0-9]+' "$SERIAL" | tail -n 1 | cut -d= -f2 || true)
	if [ -n "$VT" ] && [ "$VT" -ge 1 ] && [ "$VT" -le 12 ]; then
		echo "==> switching to VT $VT for the screenshot"
		echo "sendkey ctrl-alt-f$VT" | socat - "UNIX-CONNECT:$MON" >/dev/null 2>&1 || true
	fi
	sleep 5
	echo "screendump $RES/screen.ppm" | socat - "UNIX-CONNECT:$MON" >/dev/null 2>&1 || true
	sleep 2
	command -v convert >/dev/null && [ -f "$RES/screen.ppm" ] && convert "$RES/screen.ppm" "$RES/screen.png" || true
	# The image powers itself off after the report.
	for _ in $(seq 1 90); do kill -0 "$QEMU" 2>/dev/null || break; sleep 1; done
fi
kill "$QEMU" 2>/dev/null || true
wait "$QEMU" 2>/dev/null || true

echo "==> self-check lines:"
grep -a 'THRONE-' "$SERIAL" || true
echo "==> result: $result"
[ "$result" = ok ]
