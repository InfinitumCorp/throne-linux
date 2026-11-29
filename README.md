# THRONE][LINUX

THRONE][LINUX is Infinitum's amnesic, privacy-first operating system in the THRONE family, built on Debian 13 "trixie". It follows Tails: it runs from RAM, sends everything through Tor, and forgets the session at shutdown unless you opt into an encrypted persistent volume.

| Edition | Status |
|---|---|
| Live USB (console, desktop) | Builds in CI and boots in QEMU |
| Installed (THRONE computers and servers) | Designed, not built yet |
| Phone | Options listed for a decision in the design doc |

- Design: [docs/DESIGN.md](docs/DESIGN.md)
- Open questions: [docs/OPEN-QUESTIONS.md](docs/OPEN-QUESTIONS.md)
- Building and testing: [docs/BUILDING.md](docs/BUILDING.md)

## Layout

```
live/
  bootappend               kernel command line for the live system
  config/                  live-build config shared by every flavour
    package-lists/         what is installed (recommends are off)
    includes.chroot/       files copied into the image (firewall, torrc, hardening)
    hooks/normal/          scripts run inside the image after packages install
  flavours/console|desktop/config/   flavour-specific additions
scripts/
  build-live.sh            lb config + lb build (root, Debian 13)
  build-in-docker.sh       same, inside a privileged debian:trixie container
  test-boot-qemu.sh        boot an ISO in QEMU and wait for the self-check
installed/                 installed edition (mkosi), next pass
mobile/                    phone edition, pending a decision
```

Status: these are pre-release test builds. CI images are unsigned and are not ready for real-world use.
