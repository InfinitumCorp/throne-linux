# THRONE][LINUX: design

THRONE][LINUX (working name) is Infinitum's own Linux operating system in the THRONE family, next to THRONE][OS on Android. It follows Tails: amnesic by default, privacy first, and every connection goes out through Tor. One codebase is meant to produce three deliverables:

| Edition | What it is | State in this first pass |
|---|---|---|
| **Live USB** | Boots from a USB stick. Runs from RAM, writes nothing to the host computer, with an optional encrypted persistent volume. | Builds in CI, boots in QEMU, passes an in-image self-check |
| **Installed** | Preinstalled on Infinitum THRONE computers and servers. Full-disk encryption, hardened kernel and services, verified/secure boot where possible. A server profile with no desktop. | Design only |
| **Phone** | THRONE][LINUX on Android phones. | Feasibility research and options for William (below). Nothing is built. |

Design as of 29 Nov 2026. Nothing here is a certification, and THRONE][LINUX should not be described as accredited or military grade. Military products (ÆTHER and related) stay out of this public repository.

## Contents

- [Threat model](#threat-model)
- [Base and build system](#base-and-build-system)
- [Live USB edition](#live-usb-edition)
- [Installed edition](#installed-edition)
- [Phone edition](#phone-edition)
- [Build pipeline and reproducibility](#build-pipeline-and-reproducibility)
- [Update and signing model](#update-and-signing-model)
- [Networking: Tor and VEIL](#networking-tor-and-veil)
- [Persistence](#persistence)
- [Hardening](#hardening)
- [Identity: Cumulus ID](#identity-cumulus-id)
- [Analytics](#analytics)
- [Branding](#branding)
- [Roadmap](#roadmap)
- [Sources](#sources)

## Threat model

### Who THRONE][LINUX protects

- A person who must use a computer they do not trust or do not own (hotel, office, borrowed laptop) and leave no trace on it.
- A person whose network is watched or censored, including in Russia, who needs to reach the internet without revealing where they are or what they visit.
- Infinitum staff and customers running THRONE hardware who need a hardened, encrypted, centrally updated system.

### What it defends against

| Threat | Defence |
|---|---|
| Local network and ISP watching traffic | All TCP goes through Tor; DNS resolves through Tor; UDP, ICMP, IPv6 and LAN traffic are dropped |
| Websites and services learning the user's IP address | Tor; later the VEIL browser with Tor Browser-class fingerprinting defences |
| The host computer's disk keeping traces | Live root filesystem is a RAM overlay; no swap; logs in RAM; internal disks cannot be mounted from the desktop |
| Forensic examination of the USB stick after use | Nothing is written to the stick unless the user opts into an encrypted persistent volume (LUKS2, Argon2id) |
| Hardware address tracking on Wi-Fi/Ethernet | Random MAC address per boot; DHCP sends no hostname; hostname is `localhost` |
| Theft of an installed THRONE computer | Full-disk encryption bound to TPM2 plus a passphrase; Secure Boot; signed, verified system image |
| Kernel and userland exploits | Kernel boot parameters and sysctls from the Kernel Self-Protection Project recommendations; AppArmor; later a hardened kernel build |
| Malicious or tampered updates | Signed images and package repositories; keys held offline; reproducible builds so anyone can rebuild and compare |

### What it does not defend against

Tails documents the same limits, and THRONE][LINUX inherits them:

- A compromised BIOS/UEFI firmware, hardware keylogger or a malicious USB controller on the host computer.
- A global adversary who can watch both ends of a Tor circuit.
- The user signing in to an account that identifies them, or mixing identities within one session.
- Cold-boot attacks on RAM right after shutdown. Tails wipes memory at shutdown; THRONE][LINUX does not yet (see [Roadmap](#roadmap)).
- Phone basebands, which are outside the OS on every phone option below.

## Base and build system

### Decision

**Debian 13 "trixie" as the base for all editions.** The **live USB edition is built with Debian live-build**. The **installed edition will be built with mkosi**. Both start from the same Debian package set and the same `/etc` hardening files, so the editions differ in image format, not in what is inside.

### Why Debian

- It is what Tails uses. Tails 7.x has been based on Debian 13 since Tails 7.0 (September 2025), so the amnesic live-system tooling we depend on (live-boot, live-config, persistence) is maintained against exactly this release.
- Stable release with security support. Trixie is the current stable release, maintained through point releases (13.7 was published 12 September 2026).
- Signed Secure Boot chain out of the box: `shim-signed` and `grub-efi-amd64-signed`. Debian re-signed shim in 2026 for the 2023 Microsoft UEFI CA, which matters because the 2013 CA has expired.
- Reproducible builds are an active Debian project, including live images.
- Tor, AppArmor, nftables and cryptsetup are first-class packages.
- Mobian and FuriOS (the phone options below) are also Debian-based, so the phone edition can share packages.

Arch was considered and rejected: rolling releases make signed, reproducible, long-lived images harder, and there is no maintained amnesic live-system stack comparable to live-boot.

### Why live-build for the live USB, and mkosi for installed systems

| | live-build | mkosi |
|---|---|---|
| Version on trixie | 1:20250505+deb13u1 (1:20250814 in forky/sid) | 25.x on trixie; upstream 27.1 as of late Sep 2026 |
| Strength | Hybrid ISO for USB/DVD, live-boot RAM overlay, live-boot persistence: exactly the Tails model | Disk images with systemd-boot, Unified Kernel Images, dm-verity, systemd-repart, A/B updates via systemd-sysupdate, Secure Boot signing |
| Weakness | Not designed for installed, image-based systems | No built-in amnesic live-boot stack |
| Used for | Live USB edition (now) | Installed desktop and server (next pass) |

Using both is deliberate: each tool is the standard choice for its job, and both are packaged in Debian.

## Live USB edition

What is built today (`live/`, `scripts/`):

- Debian 13 trixie, amd64, `iso-hybrid` image that can be written to a USB stick with `dd` or any image writer, and also boots as a DVD or in a VM.
- Two flavours:
  - **console**: text console, wired networking via systemd-networkd. Smallest image; also the base for a future rescue/server-install image.
  - **desktop**: minimal GNOME (GDM autologin as user `throne`, GNOME Console, Files, Settings), light theme, white background, Inter font, privacy settings off by default.
- Amnesic by default: root filesystem is an overlay on RAM (live-boot), swap is masked, journal is volatile, core dumps are off, no background apt timers, and a polkit rule stops the desktop from mounting or unlocking the host's internal disks.
- All networking goes through Tor (see [Networking](#networking-tor-and-veil)).
- Kernel hardening parameters and sysctls (see [Hardening](#hardening)).
- Live user `throne` has no sudo (`noroot`). An admin password chosen at boot, as Tails does, is an open question.
- Recommends are off, so the package lists in `live/config/package-lists/` are the full description of what is installed. Each build publishes a `.packages` manifest.
- `throne-persistence-create` (experimental) turns a partition into an encrypted persistent volume.

CI builds both flavours on every pull request and boots each ISO in QEMU (see [Build pipeline](#build-pipeline-and-reproducibility)).

## Installed edition

Planned for the next pass, built with mkosi from the same package lists and hardening files:

- **Image-based, read-only `/usr`** verified with dm-verity, booted as a signed Unified Kernel Image by systemd-boot. Debian's shim stays first in the chain so stock firmware with Secure Boot on can boot it; on THRONE hardware Infinitum can enrol its own keys and drop the Microsoft CA.
- **A/B updates** with systemd-sysupdate: a new signed image is downloaded to the inactive slot and booted next time, with automatic fallback if it fails to boot.
- **Full-disk encryption**: LUKS2 created on first boot by systemd-repart, unlocked by TPM2 bound to the Secure Boot state (PCR 7) plus a PIN or passphrase. A recovery key is printed once at setup.
- **Profiles**:
  - *desktop*: the live desktop, without amnesia, with VEIL as the default network path and Tor available.
  - *server*: no desktop, SSH with keys only (or no SSH and management over a VEIL/WireGuard tunnel), nftables default-deny, unattended security updates via image updates, auditd.
- **Hardened services**: systemd sandboxing (`ProtectSystem=strict`, `NoNewPrivileges`, `SystemCallFilter`) on every Infinitum service; AppArmor enforcing.
- **Hardened kernel**: start with Debian's kernel plus lockdown (`lockdown=integrity`) and the KSPP parameters; evaluate a THRONE kernel build with extra hardening options once the build farm can sign it.
- Installation on THRONE hardware happens at the factory by writing the signed image; a USB installer can be derived from the live console flavour.

## Phone edition

### The short answer

A real THRONE][LINUX phone needs a phone whose bootloader can be unlocked and whose hardware is supported by mainline Linux or by a Halium port. **The TECNO KM4 is not that phone.** The realistic options are below; choosing one is William's decision.

### What we know about the KM4

From the THRONE][OS design (InfinitumCorp/throne-os, `docs/DESIGN.md`): the KM4 is a TECNO Spark Go 2 (KM4-RU) on a Unisoc chip (T7250 per spec sheets, T616/UMS9230 per community flashing write-ups) running Android 15 / HiOS 15. Unisoc platforms are widely reported as not officially unlockable, and an unofficial unlock attempt on a KM4 has been reported to brick it ("NO VALID OS FOUND"). Generic reports for TECNO devices say the stock `fastboot flashing unlock` command is rejected, and some Unisoc TECNO models reject signed unlock attempts too. There is no postmarketOS, Mobian or Droidian port for this phone, and Halium-based ports target devices that shipped with older Android versions (Droidian documents Android 9 and later, with Halium 12 as its newest toolchain; Halium is reported not to keep up with Android 15/16).

### Options

| Option | What William gets | Bootloader unlock | Effort | Honest limits |
|---|---|---|---|---|
| **A. Stay on Android, ship THRONE][LINUX as a Linux environment inside it** | A THRONE][LINUX userland (same Debian packages, Tor, tools) in a VM via Android's Linux Terminal (AVF) where the chip supports it, or a container app otherwise | No | Low to medium | Not an OS replacement; Android stays in charge. AVF needs non-protected VM support from the chip vendor; the KM4's Unisoc chip is unlikely to have it, so on the KM4 this would be a container app, which is weaker |
| **B. Pixel + GrapheneOS for the hardened phone, THRONE][LINUX on desktop/server** | The strongest phone security available (already recommended in the THRONE][OS design) with THRONE][OS apps on top | Yes, then relocked to GrapheneOS keys | Low | It is Android, not Linux. This is the security-first answer, not the "Linux on the phone" answer |
| **C. A Linux-first phone: FuriLabs FLX1s** | A phone that ships with FuriOS (Debian 13 base, Phosh UI), hardware switches for microphone, cameras and modem/GPS, Android app support; THRONE][LINUX packages can be layered on or a THRONE image derived | Open by design | Medium | MediaTek Dimensity 900, Halium-based (vendor Android kernel underneath). User reports mention carrier data issues in some countries. About US$550 at launch |
| **D. Mainline Linux on a supported Android phone** | THRONE][LINUX built on postmarketOS or Mobian for well-supported devices (postmarketOS lists the Pixel 3a and Fairphone 4 among its better-supported devices; check the wiki per device) | Yes | High | Older hardware; calls, suspend, cameras and GPU vary per device; no verified boot comparable to Pixel; Alpine base for postmarketOS means a second package base |
| **E. Unlock the KM4 anyway** | — | Unofficial tools only | High, with brick risk | Not recommended: reported bricks, no Linux port, no relockable verified boot, loses HiOS radio integration |

**Recommendation:** B for the hardened phone William carries (consistent with the THRONE][OS design), A as the low-cost way to have THRONE][LINUX tools on any Android phone, and C if Infinitum wants a phone that actually runs THRONE][LINUX as its OS, starting with one evaluation unit. D is a research track; E should not be pursued.

## Build pipeline and reproducibility

```
git push / pull request
  └─ GitHub Actions (runs-on: ${{ vars.CI_RUNNER || 'ubuntu-latest' }})
       ├─ scripts/build-in-docker.sh <flavour>
       │    └─ debian:trixie container (--privileged)
       │         └─ scripts/build-live.sh → lb config + lb build
       │              → out/throne-linux-live-<flavour>-amd64.iso (+ .sha256, .packages, .build-info)
       └─ scripts/test-boot-qemu.sh
            └─ QEMU (KVM when available) boots the ISO's kernel, initrd and squashfs
                 with throne.ci=1; the image's throne-boot-report.service checks
                 RAM root, no swap, firewall, Tor, (desktop) GDM + GNOME Shell,
                 prints THRONE-BOOT-OK/FAIL on the serial port and powers off
```

- Matrix of `console` and `desktop`; `concurrency` cancels superseded runs; no scheduled workflows. ISOs are kept as artifacts for 7 days, boot logs and screenshots for 14.
- The same scripts run on any Linux machine with Docker, so a build does not depend on GitHub.
- **Reproducibility, today:** `SOURCE_DATE_EPOCH` is the commit time; the build container's image digest, the full package manifest and the build info are published with every ISO. Builds use `deb.debian.org`, so two builds on different days can pick up different security updates.
- **Reproducibility, next:** pin both mirrors to one `snapshot.debian.org` timestamp per release (already supported through `THRONE_MIRROR` / `THRONE_SECURITY_MIRROR`), pin the build container by digest, and add a CI job that builds twice and compares checksums with `diffoscope`. Debian's own reproducible live-image work reports the squashfs as reproducible but not yet the whole ISO; we expect to need the same fixes.

## Update and signing model

| Edition | Update unit | Signed by | Verified by |
|---|---|---|---|
| Live USB | Whole ISO per release (plus, later, incremental upgrades like Tails) | Release key, detached OpenPGP signature on the ISO and its SHA-256 | User with the published key fingerprint; the live system's upgrader |
| Installed | Signed dm-verity image + UKI per release, via systemd-sysupdate | Image signing key; UKI signed with the Secure Boot key | Firmware (Secure Boot) → shim/systemd-boot → UKI → dm-verity root hash |
| Infinitum packages | apt repository for THRONE packages (branding, VEIL, tools) | Repository key | apt (`signed-by=` per repository) |

Key handling:

- No signing key is ever stored in this public repository or in GitHub Actions secrets for unattended release signing. CI produces unsigned test builds only.
- Release keys are generated offline, kept on hardware tokens, with a separate offline root key that certifies them. Releases are signed by a person, after comparing the checksum of an independent rebuild.
- Private edition configuration (for example ^KETER) lives outside this public repository and is applied at build time from a private location.

## Networking: Tor and VEIL

Live edition today:

- **Tor is the only process allowed to reach the network** (`/etc/nftables.conf`, installed from `live/config/includes.chroot/usr/share/throne/etc/nftables.conf`).
- Every other TCP connection is transparently redirected to Tor's `TransPort` (9040); DNS goes to Tor's `DNSPort` on 127.0.0.1:53; `.onion` names are mapped into 10.192.0.0/10 so they work transparently. Everything else (UDP except DHCP, ICMP, IPv6, LAN) is rejected and logged.
- A SOCKS port (9050) with stream isolation is available for applications that support it; the browser should use it rather than the transparent proxy.

Known gaps for the next pass:

- **Clock:** Tor needs a roughly correct clock and NTP is blocked. Tails solves this with a time sync over Tor after bootstrap; we need the same.
- **Bridges and censorship:** in Russia, direct Tor connections are commonly blocked. We need bridge support (obfs4, Snowflake, WebTunnel) and a first-boot screen to choose them, like Tails' Tor Connection assistant.
- **Browser:** the live image has no browser yet. Options are VEIL Browser (Infinitum's own), Tor Browser, or both. Firefox ESR over a transparent proxy is not good enough because it is easy to fingerprint.
- **VEIL:** VEIL is Infinitum's VPN and browser. On the installed edition VEIL should be the default network path, with Tor as an option and as the route used to reach VEIL where VEIL is blocked. On the live edition the question is whether VEIL runs over Tor, replaces it, or is offered as a choice at boot (see [OPEN-QUESTIONS.md](OPEN-QUESTIONS.md)). The VEIL start page keeps its Tor guarantee and gets no analytics.
- Transparent proxying gives weaker stream isolation than per-application SOCKS ports. Tails avoids transparent proxying for that reason; once a browser and the main apps are configured for SOCKS, the transparent redirect can become a "block, don't proxy" rule.

## Persistence

- **Off by default.** Without the boot options below, the session is fully amnesic even when a persistent volume exists.
- Volume: a LUKS2 partition (Argon2id) with an ext4 filesystem labelled `persistence`, on the live USB stick or a second stick, containing a `persistence.conf`. Today only `/home` is kept.
- Enable at the boot menu by adding `persistence persistence-encryption=luks`; live-boot asks for the passphrase in the initramfs.
- `throne-persistence-create /dev/PARTITION` (experimental) formats an existing empty partition. It refuses mounted partitions and the running live medium, and asks the user to type `ERASE`.
- Next pass: a boot-menu entry for persistence, a graphical setup that creates the partition in free space on the stick (like Tails' Persistent Storage), and a choice of what persists (Tor bridges, Wi-Fi networks, VEIL settings, documents).

## Hardening

Live edition today:

- **Kernel parameters:** `slab_nomerge init_on_alloc=1 init_on_free=1 page_alloc.shuffle=1 randomize_kstack_offset=on vsyscall=none debugfs=off ipv6.disable=1`.
- **sysctls** (`/etc/sysctl.d/90-throne-hardening.conf`): `kptr_restrict=2`, `dmesg_restrict=1`, `perf_event_paranoid=3`, no unprivileged BPF, BPF JIT hardening, `kexec_load_disabled=1`, Yama ptrace scope 2, SysRq off, protected FIFOs/regular files/links, no suid core dumps, no ICMP redirects or source routing, TCP timestamps off, IPv6 off.
- **AppArmor** enforcing, with Debian's profiles and Tor confined by its `system_tor` profile. Debian's `apparmor.service` skips loading profiles on a Debian Live overlay root, so THRONE][LINUX overrides that condition (`/etc/systemd/system/apparmor.service.d/throne-live.conf`). The CI self-check fails if no profile is enforced or Tor is unconfined.
- **No swap, volatile journal, no core dumps.**
- Live user without sudo.

Next: kernel lockdown, module-signing enforcement, a hardened memory allocator for selected services (evaluate `hardened_malloc` on Linux), memory wipe at shutdown, USB device policy (USBGuard) on installed systems, and a CIS/STIG-style audit of the installed server profile with a scanner such as OpenSCAP. Results should be reported as "aligned with", never as "certified".

## Identity: Cumulus ID

The Infinitum rule is that apps sign people in with Cumulus ID, never with an app-local password.

- **Live edition:** there is no sign-in. The live user is created fresh at every boot and forgotten at shutdown, as in Tails. Anything that needs an account (VEIL, Cumulus apps) uses Cumulus ID inside that app, over Tor.
- **Installed edition:** desktop sign-in should use Cumulus ID through OpenID Connect at the login screen, with an offline-capable cached credential so the computer can still be unlocked without a network. Ubuntu's `authd` (OIDC brokers for PAM/NSS) is the closest existing component to evaluate; it would need a Cumulus ID broker. Full-disk encryption still needs a local secret before any network exists (TPM2 plus PIN), which is a disk-unlock secret rather than an app password.
- **Server profile:** administrators sign in with SSH keys or short-lived certificates issued after a Cumulus ID login, not passwords.
- Cumulus ID must be reachable from Russia without a VPN, via the Cumulus ID mirror. On the live edition, traffic goes through Tor anyway.

These need William's confirmation (see [OPEN-QUESTIONS.md](OPEN-QUESTIONS.md)).

## Analytics

None. THRONE][LINUX is a privacy-first, amnesic operating system in the same category as the VEIL Tor start page, so it has no Amplitude or other telemetry in the OS or its live images. This is an open question only in the sense that William should confirm it.

## Branding

- Name: **THRONE][LINUX** (working name, to confirm). OS ID `throne`, `ID_LIKE=debian`.
- Look: white, minimal, black ink on white, matching THRONE][OS. The desktop uses a plain white background, the light GNOME style and the Inter typeface.
- Only official Infinitum names and logos. This first pass uses the wordmark as text only; no logo, boot splash or GRUB theme was made, because official logo files are needed first (see open questions).
- Boot menu, Plymouth splash, GDM and the desktop will carry the official THRONE mark once the assets are provided.
- Editions follow THRONE][OS: ARCH//ANGEL as the public build; ^KETER builds are private and configured outside this repository.

## Roadmap

1. **This pass:** design, live ISO (console + desktop) building in CI and booting in QEMU with a self-check.
2. **Live, fixed after the first boot tests:** AppArmor profiles were not loaded at all in the live session, IPv6 was only disabled by sysctl after interfaces came up, and the CI screenshot showed the kernel console instead of GNOME. All three are now fixed and checked in CI.
3. **Live, next:** Tor bridges and connection assistant, time sync over Tor, browser (VEIL/Tor Browser), boot-menu entries (amnesic / persistence / troubleshooting), graphical persistence setup, memory wipe at shutdown, UEFI + Secure Boot boot test in CI (OVMF), boot-menu path test, official branding.
4. **Reproducibility:** snapshot-pinned mirrors, digest-pinned container, double-build check.
5. **Installed edition:** mkosi images (desktop, server), UKI + dm-verity + systemd-sysupdate, TPM2 FDE, Cumulus ID login prototype.
6. **Signing:** offline release keys, signed ISOs, THRONE apt repository.
7. **Phone:** depending on William's choice above.

## Sources

Checked on 29 Nov 2026.

- Debian 13 point releases: [13.7](https://www.debian.org/News/2026/20260912.en.html), [13.6](https://www.debian.org/News/2026/20260711.en.html)
- live-build package: [tracker.debian.org/pkg/live-build](https://tracker.debian.org/pkg/live-build)
- mkosi: [tracker.debian.org/pkg/mkosi](https://tracker.debian.org/pkg/mkosi), [github.com/systemd/mkosi/releases](https://github.com/systemd/mkosi/releases)
- Tails on Debian 13: [Tails 7.0 release](https://blog.torproject.org/new-release-tails-7_0/), [Tails 7.6](https://www.helpnetsecurity.com/2026/03/27/tails-7-6-released/), [Tails features](https://tails.net/doc/about/features/)
- Secure Boot in Debian: [wiki.debian.org/SecureBoot](https://wiki.debian.org/SecureBoot), [CA changes](https://wiki.debian.org/SecureBoot/CAChanges)
- Reproducible live images: [wiki.debian.org/ReproducibleInstalls/LiveImages](https://wiki.debian.org/ReproducibleInstalls/LiveImages)
- postmarketOS: [v26.06 release](https://postmarketos.org/blog/2026/06/21/v26.06-release/), [device categories](https://docs.postmarketos.org/pmaports/main/packaging/device-categorization.html), [device list](https://wiki.postmarketos.org/wiki/Devices)
- Droidian: [FAQ](https://docs.droidian.org/faq), [porting guide](https://docs.droidian.org/porting-guide)
- FuriLabs FLX1s: [It's FOSS](https://itsfoss.com/news/furi-labs-flx1s/), [Liliputing](https://liliputing.com/flx1s-is-a-new-linux-phone-thats-mostly-a-downgrade-from-the-flx1/)
- Android Linux Terminal / AVF: [It's FOSS](https://itsfoss.com/news/google-android-linux-terminal-rollout/), [Android Authority](https://androidauthority.com/snapdragon-android-linux-terminal-3732212)
- TECNO bootloader reports (third-party, unverified): [unlock wall of shame: TECNO](https://tangled.org/zenfyr.dev/bootloader-unlock-wall-of-shame/tree/main/brands/tecno/README.md), [fastboot "unknown cmd" on TECNO](https://pupuweb.com/how-to-fix-failed-remote-unknown-cmd-fastboot-error-command-failed-on-tecno-devices)
- KM4 details: InfinitumCorp/throne-os `docs/DESIGN.md`
