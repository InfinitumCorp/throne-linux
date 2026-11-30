## BUILD-STATUS

### Live-Image
- live/ [exists]
- scripts/build-live.sh [exists]
- scripts/build-in-docker.sh [exists]
- scripts/test-boot-qemu.sh [exists]
- docs/ [exists]

### Known Gaps
- Infinitum branding is not yet integrated.
- VEIL Browser and VEIL VPN are not yet integrated.
- Cumulus://Suite is not yet integrated.

## Next Steps
- Integrate Infinitum branding.
- Integrate VEIL Browser and VEIL VPN.
- Integrate Cumulus://Suite.

## Notes
- The USB-bootable ISO pipeline should continue to work.
- Branding is Infinitum-only.

## Build Commands
- build-live: `scripts/build-live.sh`
- build-docker: `scripts/build-in-docker.sh`
- test-boot: `scripts/test-boot-qemu.sh`
