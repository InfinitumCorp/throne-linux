# THRONE][LINUX — iOS-styled shell layer

*Infinitum Corporation® · THRONE family*

User directive, verbatim: **THRONE] is an OS Linux based, styled like iOS/macOS — it ships
with Infinitum products as apps. Fleet Health Console™ is a separate app.**

This directory is the design layer that sits on the existing Debian 13 live-build system
(`live/` in the repo root) without touching its amnesic/Tor/hardening behaviour.

## Contents

| Path | What it is |
|---|---|
| `OS-DESIGN.md` | Authoritative shell spec: iOS/macOS grammar mapped onto GNOME on Debian 13 |
| `APP-CATALOG.md` | The shipped app deck; Fleet Health Console™ as first-class separate app |
| `tokens/os-tokens.json` | W3C-DTCG token file driving both docs and implementation |
| `frames/*.svg` | Vector mocks: desktop home + menu bar + dock, Control Center module cards, lock screen |
| `prototype/shell.html` | Working single-file simulation — traffic-light chrome, macOS menu bar, Launchpad grid, floating dock with running dots, Control Center module cluster (toggles/sliders/Focus chips), toast "launches" |
| `../catalog/throne-apps.json` | Canonical machine-readable app deck (`throne-app-deck.v1`) — single source shared by image integration scripts |

## Single source of truth

Product names and URLs come from
[`repos/throne-os/apps/throne-suite/src/main/assets/products.json`](../../throne-os/apps/throne-suite/src/main/assets/products.json)
(filtered to edition=all); the Linux deck adds exactly one local entry:

**Fleet Health Console™** — separate native app (`ai.infinitum.FleetHealthConsole.desktop`,
Exec `/opt/throne-fleet-console/throne-fleet-console %U`), packaged from the existing
Fleet Console codebase with a deb/electron-builder target. It appears in the dock,
Launchpad, *and* as a Control Center module card that opens the real app.

## Try the prototype

Open `prototype/shell.html` in any browser:

- click **Control Center** in the top bar → Big-Sur-style module cards (VEIL VPN / Tor /
  Wi-Fi toggles, Focus chips, brightness/sound sliders, Fleet card → “Open console…”)
- click any tile → launch toast
- <kbd>Esc</kbd> closes the panel

Reduced-motion respected; no blur over content anywhere (privacy law).
