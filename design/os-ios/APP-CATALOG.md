# THRONE][LINUX — Shipped-app catalog (14 tiles)

**Status:** v1.0 · 2026-12-07 · Companion to [OS-DESIGN.md](OS-DESIGN.md)
**Law:** THRONE][LINUX ships with **all Infinitum products as apps**, each a first-class tile inside the single App-Grid folder **Infinitum** (pages auto-paginate at GNOME's 24-tile/page cap; both pages below are far under it). *Fleet Health Console™ is its own separate app and tile — first-class, never nested.*

## Decisions

1. **VEIL: ONE tile (`ai.infinitum.veil.desktop`), not two.** VPN and browser are one brand surface (`VEIL<>™`). The VPN switch lives in Control Center's connectivity card where the OS already surfaces routes (§2 Shell map, OS-DESIGN); duplicate launcher tiles would split brand identity and clutter page 1 of 14 rows. Secondary entries survive as `.desktop` **Actions**: `New Private Window`, `Connect VEIL VPN` — right-click/touch-and-hold mirrors macOS Dock context menus.
   - URL strategy follows products.json: browser tile → `https://infinitumveil.app`; when the VPN client ships a Linux build it upgrades this tile to native without changing the id.
2. **Naming precedence:** mission brief verbatim marks > Infinitum-kit README v2 > products.json. Where products.json disagrees (`FABRIC™`, `$FIRM Wallet™`, `VEIL</>™`) the kit/mission spellings govern; discrepancies noted per-row so backends can alias.
3. **Grid composition:** APP-CATALOG order == tile order == reading order on `frames/home-desktop.svg`.

## Catalog

| Tile # | Product name (verbatim) | App id (.desktop) | One-line purpose | Icon mark source (monochrome glyph) | Folder placement | Launch strategy |
|---|---|---|---|---|---|---|
| 01 | :\ARCHITECT\™ | `ai.infinitum.architect.desktop` | AI execution workspace — plan→build→run outcomes. | Double backslash strokes `\:\` + execution caret | Infinitum · Page 1, slot 1 | Web tile → `https://rchtch.app` (alias cndctr.app); native deb later |
| 02 | SCALVS.ai™ | `ai.infinitum.scalvs.desktop` | AI workforce: agent roster, workflow builder, browser ops. | Orbiting node: filled dot + elliptical orbit stroke + `.ai` micro-caption | Infinitum · Page 1, slot 2 | Web tile → `https://scalvs.app` |
| 03 | ei·det·ic™ | `ai.infinitum.eidetic.desktop` | Photographic-memory identity & record search with consent controls. | Eye almond (two arcs) + ink pupil dot | Infinitum · Page 1, slot 3 | Web tile → `https://infinitumcorporation.ai/products/eidetic` |
| 04 | [HRVST]™ | `ai.infinitum.hrvst.desktop` | Capture inbox with privacy filters & licensing offers. | Bracket pair `[ ]` framing a grain sprig triangle | Infinitum · Page 1, slot 4 | Web tile → `https://infinitumcorporation.ai/products/hrvst` |
| 05 | METATRON¹⁰⁰™ | `ai.infinitum.metatron.desktop` | Life board, home control, business view — household OS. | Circle + 8 radial ticks rotor with superscript ¹⁰⁰ caption | Infinitum · Page 1, slot 5 | Web tile → hub page (URL TBD — absent from products.json, see Sources note) |
| 06 | +SPCTR™ | `ai.infinitum.spctr.desktop` | AI CRM: pipeline stages, account research, next-best-action radar. | Crosshair `+` within open circle | Infinitum · Page 1, slot 6 | Web tile → `https://id.cumuluscloud.app` (products.json: id.cumuluscloud.app package opens same site) |
| 07 | Cumulus://Cloud™ | `ai.infinitum.cumulus-cloud.desktop` | Cloud suite: compute & storage, CID, Cumulus://Mail entry. | Cloud outline + `://` slash-dots inside | Infinitum · Page 1, slot 7 | Web tile → `https://cumuluscloud.app` |
| 08 | FabriC++™ | `ai.infinitum.fabric.desktop` | Secure communications: encrypted rooms, permissioned data, contact fabric. | Curly braces `{ }` + `++` superscript strokes | Infinitum · Page 1, slot 8 (leads Page 2) | Web tile → `https://infinitumfabric.app` (products.json name: FABRIC™ — aliases retained) |
| 09 | VEIL<>™ | `ai.infinitum.veil.desktop` | Tor-first private browser + always-on VEIL VPN identity (see Decision 1). | Angle chevrons `<>` over veil-lens horizontal line | Infinitum · Page 1, slot 9 | Web tile now → `https://infinitumveilvpn.app` (deck-canonical; browser alias `https://infinitumveil.app`); `.desktop Actions`: New Private Window / Connect VEIL VPN; native deb tracks `com.infinitum.veilvpn` Linux build |
| 10 | $FIRM™ Wallet & DEX | `ai.infinitum.firm-wallet.desktop` | Self-custody wallet with built-in DEX and product tokens. | `$` currency stroke with double-bar accent | Infinitum · Page 1, slot 10 | Web tile → `https://firmwallet.app` |
| 11 | $Firmament Network™ | `ai.infinitum.firmament.desktop` | Trust layer: ledger stream, attestations, trust graph. | Three ledger rules with node dots at alternating ends | Infinitum · Page 1, slot 11 | Web tile → `https://firmnetwork.app` |
| 12 | Project Tokens™ | `ai.infinitum.project-tokens.desktop` | Token registry, $FIRM pairing, verified rewards & issuance. | Nested hexagon pair, inner solid dot | Infinitum · Page 1, slot 12 | Web tile via `$FIRM` product-tokens registry (URL TBD — absent from products.json) |
| 13 | Fleet Health Console™ **(NEW)** | `ai.infinitum.FleetHealthConsole.desktop` | First-class fleet telemetry: device health across THRONE computers — separate app, own tile, never nested in #THRONE. | Shield outline + heartbeat polyline + live-status blue dot Ø4 | Infinitum · Page 1, slot 13 | **Native Electron deb** from `repos/throne-os/windows/fleet-console` — linux deb target present (executableName `throne-fleet-console` → installs `/opt/throne-fleet-console/`), Exec `/opt/throne-fleet-console/throne-fleet-console %U`, appId `ai.infinitum.throne.fleet.console` kept, deb packageCategory `utils` (see `notes/THRONE-DEB-NOTES.md`) |
| 14 | #THRONE™ | `ai.infinitum.throne.desktop` | Computers hub — device lineup, on-device AI, private cloud; opens local docs/hub, offline-first. | Hash `#` fused with monitor baseline stroke | Infinitum · Page 1, slot 14 (terminates grid row 3 composition) | Local link → `/usr/share/throne/hub/index.html` (docs hub baked into image; no network dependency). Online fallback page TBD |

> Grid placement table intentionally lists all 14 under “Page 1” of the folder-opened composition used by `home-desktop.svg` (6-wide dynamic rows: 6+6+2). When the folder exceeds 24 apps or paginates to fixed pages, slots carry over unchanged.

### Installable-native today vs web-tiles

| State | Apps |
|---|---|
| **Installable Linux/Electron build exists** | Fleet Health Console™ only (`repos/throne-os/windows/fleet-console` electron-builder project; needs **deb target added** — flagged above) |
| **Web-tiles at ship (live product sites reachable)** | :\ARCHITECT\™, SCALVS.ai™, ei·det·ic™, [HRVST]™, +SPCTR™, Cumulus://Cloud™, FabriC++™, VEIL<>™, $FIRM™ Wallet & DEX, $Firmament Network™ |
| **Local/static (no network needed)** | #THRONE™ (in-image docs hub) |
| **TBD page / not yet public** | METATRON¹⁰⁰™, Project Tokens™ (absent from products.json; kit README carries names/features — sources below) |

### Dock favourites (mac tray order)

Files · VEIL<>™ · Cumulus Mail · Console · System Settings · :\ARCHITECT\™ · SCALVS.ai™ · **Fleet Health Console™** · ei·det·ic™ ─ divider ─ minimized-window zone · Infinitum folder · Trash

### Reconciliation with the canonical machine deck

The image-integration source of truth is [`design/catalog/throne-apps.json`](../catalog/throne-apps.json) (`throne-app-deck.v1`, maintained by the shell-layer workstream). Mapping notes:

- **Fleet Health Console™** carries that deck's exact `desktopId` `ai.infinitum.FleetHealthConsole.desktop` — the single deliberate CamelCase slug; every other tile follows the lowercase-kebab `ai.infinitum.<slug>.desktop` convention above.
- Deck logical ids map onto slugs: `cumulus-id` → spctr, `veil-vpn` → veil (one tile by design, matching Decision 1), `fabric` → fabric, `project-tokens` → project-tokens.
- The deck additionally defines entries outside this mission's 14 product tiles — `corporation` (company-site web tile), `throne-start` (menu-bar Apple-menu analogue) and `launchpad` (system action) plus a `dockOrder`. Those are shell furniture, not product tiles; the App-Grid **Infinitum** folder contents remain exactly the 14 rows above. Final dock composition merge (this doc's mac-tray order vs deck `dockOrder`) is an integration decision for the lead.

### Sources (read 2026-12-06/07)

- `repos/throne-os/apps/throne-suite/src/main/assets/products.json` — ids, urls, packages
- `infinitum/deliver … tools/products.py` dataset — METATRON¹⁰⁰™ & Project Tokens™ rows, NEW-capability names (Fleet Health Console™ appears under #THRONE™ NEW but ships separately per William)
- `repos/throne-os/windows/fleet-console/electron-builder.yml` — win-only targets inspection
- Mission brief marks list (William, 2026-12-07)
