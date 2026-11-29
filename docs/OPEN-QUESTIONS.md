# Open questions for William

Decisions this first pass could not make on its own. Each has a working default so work can continue; nothing below is final until William says so.

## Name and branding

1. **Name.** Is the OS called **THRONE][LINUX**, or something else in the THRONE family? *Default: THRONE][LINUX, repo `throne-linux`, OS ID `throne`.*
2. **Logos.** Please provide the official THRONE / Infinitum logo files (SVG preferred) to use on the boot menu, boot splash, login screen and desktop. *Default: text wordmark only; no logo was made.*
3. **Editions.** Should ARCH//ANGEL and ^KETER apply to THRONE][LINUX as they do to THRONE][OS? If so, what differs for ^KETER, and where should its private configuration live (it must not be in this public repo)? *Default: one public build; private editions applied at build time from a private location later.*

## Phone edition

4. **Which phone path?** See the options table in [DESIGN.md](DESIGN.md#phone-edition):
   - A. THRONE][LINUX environment inside Android (no unlock; weak on the KM4)
   - B. Pixel 8 or newer with GrapheneOS for the hardened phone (already recommended for THRONE][OS)
   - C. Buy one FuriLabs FLX1s to evaluate a Linux-first THRONE phone
   - D. Research port to a mainline-supported phone
   - E. Unlock the KM4 (not recommended)
   *Default: B for the hardened phone, A as a later app, C if a Linux phone is wanted. No hardware will be bought without William's OK.*

## Network

5. **VEIL and Tor on the live USB.** Should VEIL run over Tor, replace Tor, or be a choice at boot? *Default: Tor only in the live edition; VEIL integration designed once the VEIL Linux client is available.*
6. **Browser.** Ship VEIL Browser, Tor Browser, or both on the live desktop? Is there a VEIL Browser build for Linux? *Default: no browser in this first pass.*
7. **Bridges.** Should the live system ship with built-in Tor bridges (obfs4/Snowflake/WebTunnel) and default to them for users in Russia?

## Accounts and identity

8. **Cumulus ID on installed computers.** Confirm that desktop login on installed THRONE computers should use Cumulus ID (OIDC), with an offline cached credential, and that the live USB has no sign-in at all (Tails model). *Default: as described in DESIGN.md.*
9. **Admin on the live USB.** The live user has no sudo. Should there be an optional admin password chosen at boot, as Tails does? *Default: no admin rights.*

## Analytics

10. **No telemetry.** Confirm THRONE][LINUX is excluded from Amplitude (privacy OS, same category as the VEIL Tor start page). *Default: excluded; no analytics anywhere in the OS.*

## Hardware, firmware and keys

11. **THRONE computers and servers.** Which machines (vendor/model, TPM2, Secure Boot key enrolment possible)? This decides whether we keep the Microsoft-signed shim or enrol Infinitum's own Secure Boot keys. *Default: keep Debian's signed shim until hardware is known.*
12. **Non-free firmware.** Wi-Fi and GPU on most laptops need Debian's `non-free-firmware`. Include it in the live image? *Default: free firmware only in this pass, so some Wi-Fi cards will not work.*
13. **Release signing.** Who holds the release signing keys, and on what hardware tokens? *Default: CI builds are unsigned test images; no keys are created yet.*

## Legal

14. **License.** Which license for this repository? Debian packages keep their own licenses; this is about Infinitum's own scripts and configuration. *Default: none chosen yet (all rights reserved).*
15. **Trademarks.** Is "™" required on THRONE][LINUX in user-facing text, as with THRONE][OS™?
