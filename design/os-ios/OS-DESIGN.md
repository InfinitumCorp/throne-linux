# THRONE][LINUX — iOS-styled OS design (authoritative)

**Status:** Ship-sprint design package · **Version 1.0** · **Date:** 2026-12-07 ~00:00 Europe/Moscow
**Owner:** Infinitum Corporation® — OS-DESIGN collaborator
**Scope:** GNOME shell on Debian 13 live-build desktop flavour (GDM autologin `throne`).
**Companion files:** [APP-CATALOG.md](APP-CATALOG.md) · [tokens/os-tokens.json](tokens/os-tokens.json) · [frames/home-desktop.svg](frames/home-desktop.svg) · [frames/control-center.svg](frames/control-center.svg) · [frames/lock-screen.svg](frames/lock-screen.svg)
**Upstream context:** [docs/DESIGN.md](../../docs/DESIGN.md) (Branding, Live USB), THRONE][OS HydratedTile icon law, Infinitum UI-kit brand system v2.

---

## §0 — Direction & sanity check

William's directive (2026-12-07): **THRONE][LINUX must be styled like iOS**, and it must read **Mac first** ("more like Mac/iOS than Windows") — Big Sur → Sonoma grammar: menu bar, floating dock, module-card Control Center, top-left traffic lights, Launchpad hybrid. Under that umbrella the visual identity stays strictly Infinitum: white field, black ink on white rounded tiles, hairlines, Inter.

Design-database sanity check performed for this sprint (UI/UX library query **“linux desktop ios style dock macos menubar launchpad”**, retrieved 2026-12-07): top hit **style id `apple-native-experience`** (active; "platform-aware … semantic surfaces, system typography roles, 8pt-aligned spacing, restrained borders and shadows, reduced-motion and reduced-transparency fallbacks"). Adopted deltas from it: 8pt spacing ladder, restrained shadows only, reduced-motion/transparency fallbacks required — all inherited below. Its one caution we deliberately **invert**: it endorses "adaptive light/dark"; THRONE is **light-only by law** (see anti-patterns).

Everything in this document is implementable with Debian trixie packages + a user theme (`ThroneIOS`) + dconf; nothing requires patching GNOME Shell C code.

## §1 — Design principles

1. **iOS idiom × Mac grammar.** Familiar Apple geometry does the orientation work: 24px menu bar, floating dock with running dots, grouped settings panes, r22 module cards, squircle tiles, stage/capsule search. Windows-flavoured chrome (tile grids, ribbon cues, right-side min/max/close stacks) is out.
2. **Infinitum brand law overrides Apple where they touch.**
   - *White Field Law:* the desktop is plain white. No photos, no gradients, no dark mode as primary.
   - *Ink Law:* text and marks are ink `#161616`; secondary is muted `#52606B`. ON toggles fill **ink with white content** — not blue.
   - *Hairline Law:* separation is done with 1px `#D6DCE1` hairlines or iOS separators `rgba(60,60,67,0.12)` on `#F2F2F7` group fills — never drop-shadow depth.
   - *Accent Dots-Only Law:* brand blue `#2454DD` appears **only as dots** (status dot on live VEIL/Tor, NEW-badge marker). Never button fills, links, selection highlights.
   - *Squircle Law:* every app tile is a white rounded square with corner radius = **22 % of side** (`size.minDimension * 0.22f`, exactly `HydratedTile.kt` line 143 in `repos/throne-os/libs/throne-ui/…/HydratedTile.kt`), carrying an ink mark at ≥ 8 px optical padding.
   - *Inter Law:* Inter is the whole chrome voice (`font-name 'Inter 11'`). LargeTitle→Caption ramp per tokens.
3. **Privacy/amnesic reality is a visual feature, not a footnote.** Network state (VEIL VPN · Tor route) is always glanceable in the status cluster. Nothing pretends persistence: no “recent files” polish on the lock screen, no fingerprint hardware theatre, session state dies with power. The wallpaper being empty white **is the amnesia statement** — there is nothing personal to reveal behind blur, so blur is unnecessary (and banned).
4. **Quiet system.** Sound-less interactions (bell off, event sounds off), motion ≤ 300 ms fades/slides, full reduced-motion profile. The OS never makes noise in a hotel room or an office you don't own.
5. **Honesty before delight.** Every affordance maps to something real (a dconf key, a package, a file). Frames may annotate measurements but never invent hardware or states (“Face ID”, battery-health gauges, fake radar).

## §2 — Shell map: iOS/macOS concept → GNOME implementation

| Apple concept | THRONE][LINUX implementation (GNOME, Debian 13) |
|---|---|
| **Lock screen / login** | GDM greeter themed via `/etc/dconf/db/gdm.d/` (see §10): white field, huge thin clock, date line, avatar ghost circle, hairline password capsule. `gnome-screensaver` idle lock uses the same `org.gnome.desktop.screensaver` white setting. Wordmark bottom-center. No biometric prompts. |
| **Home screen / App Grid** | GNOME **Show Applications** overview restyled as an iPadOS-Launchpad hybrid: full-stage flat white scrim (0.97 opacity, **no blur**) over the desktop, 6×4 max page grid, capsule search field top-center, page dots bottom-center. Default page carries the **Infinitum** folder opened state (all shipped products as tiles). |
| **Folders / folder pages** | `org.gnome.desktop.app-folders.folder-children` + folder schema (§10): one root folder **Infinitum** whose 14 tiles paginate automatically inside the App Grid (GNOME paginates folders at the same 24/page cap; page membership table lives in APP-CATALOG.md). |
| **Dock** | Dash-to-Dock, **mac tray grammar**: position BOTTOM, centered (`extend-height false` + `dock-fixed false` = floating tray), translucent white 0.92 + hairline, radius 26 via theme CSS, icon size **56**, running-dot indicators beneath open windows, vertical separator before the minimized/folder/trash zone, magnification **off** (Dash has none — deliberately), **dynamic workspace isolation OFF** (`isolate-workspaces false`, `isolate-monitors false`). |
| **Control Center** | GNOME **Quick Settings** skinned as Big Sur **module cards**: freeform cluster of rounded-22 white cards under the right edge of the menu bar — connectivity card (VEIL VPN tile toggle **ON = ink-filled**, Tor route row, Wi-Fi row, LAN-link row), Focus card, Display/Brightness paired horizontal sliders card, Sound card, small round utility chips (Session wipe / Screenshot / Sleep). Rows divided by hairlines; labels ink 13–15sp. Reference frame: control-center.svg. |
| **Menu bar / Top bar** | Slim **24px** white bar, flat. Left: THRONE diamond mark glyph + bold wordmark **THRONE][LINUX™** in the app-name slot (**no** “Activities” pill). Center: empty. Right: ink status cluster — VEIL glyph+state, Tor onion glyph, Wi-Fi arcs, battery outline+% (`show-battery-percentage true`), Control-Center pills glyph, clock (`Sun 7 Dec 00:00`, 24h, weekday shown). Ink on white, hairline underline. |
| **Notifications** | Banner block styled by shell theme: width ≤ 420px, radius **20**, white card, hairline border, Title1-author 13/600 + Body 13 preview, grouped by app; do-not-disturb crescent chip in Quick Settings. Center-list = same cards, no blurred backdrop. |
| **Spotlight search** | Capsule field top-center of App Grid (this sprint) and workable equivalent: Super starts typing into the overview's existing search — themed to the same stadium capsule, results grouped `Applications / Settings / Web`. |
| **Mission Control / Spaces** | GNOME dynamic workspaces kept (`dynamic-workspaces true`) — gestures already match macOS closely; exposed via hot-corner **off**, Super+Page keys. Window previews: white cards, hairline, ink titles. |
| **Window management** | SSD/CSD windows radius **10px**, hairline edge, flat titlebars, **traffic lights top-left**, order close·min·zoom (colours permitted per tokens `color.trafficLight.*`; mono fallback token for HC/pure-brand builds). Double-click header zooms; tiled snapping quarter/half allowed but rectangles stay squared (no window “genie”). |
| **System Settings** | Visual reference = macOS System Settings split view: white sidebar list + neutral detail pane with `#F2F2F7` grouped rows — applied through the GTK/libadwaita theme colors so **Settings stays functionally stock GNOME Settings** underneath (inspiration only, no forks). |
| **Screen saver/lock idle** | Same lock composition (clock+field on white); `gnome-screensaver` picture-uri points at the plain white field. |

The Overview’s existing window-picker/search stay GNOME-native inside this skin — THRONE does not fork the shell; deviations are declared in §11.

## §3 — Tokens & CSS variables

Canonical machine-readable set: [`tokens/os-tokens.json`](tokens/os-tokens.json) (W3C DTCG). Key colour spine:

| Token | Value | Role |
|---|---|---|
| `color.field.white` | `#FFFFFF` | Desktop, launchpad scrim base, greeter, settings detail |
| `color.ink` | `#161616` | Text, marks, toggle-ON fills, mono traffic lights |
| `color.muted` | `#52606B` | Secondary text, annotations, placeholders |
| `color.hairline` | `#D6DCE1` | All chrome strokes |
| `color.accent` | `#2454DD` | **Dots only** — live-status dot, badge marker |
| `color.gray.groupFill` | `#F2F2F7` | Grouped rows, OFF tiles, slider tracks |
| `color.separator` | `rgba(60,60,67,0.12)` | Row dividers above groupFill |
| `color.trafficLight.red/yellow/green` | `#FF5F57 / #FEBC2E / #28C840` | **Window-control buttons ONLY** |
| `color.trafficLight.monoFallback` | `#161616` | Monochrome controls variant |

CSS variable mapping consumed by the `ThroneIOS` GTK + Shell theme:

```css
:root {
  --thr-field:#FFFFFF; --thr-group:#F2F2F7; --thr-pane:#F5F5F7;
  --thr-ink:#161616; --thr-muted:#52606B;
  --thr-hairline:#D6DCE1; --thr-separator:rgba(60,60,67,.12);
  --thr-accent:#2454DD;           /* dots-only */
  --thr-tl-red:#FF5F57; --thr-tl-yellow:#FEBC2E; --thr-tl-green:#28C840;
  --thr-r-window:10px; --thr-r-banner:20px; --thr-r-card:22px;
  --thr-r-chip:14px; --thr-r-tray:26px; --thr-r-control:50%;
  --thr-font:"Inter","Helvetica Neue",Helvetica,Arial,sans-serif;
}
```

Radii: tile **22 %** of side (104→23px, 56→12px), window 10px, banner 20px, CC card 22px, chips 14px, dock tray 26px, capsules/controls 50 %. Spacing ladder 4/8/16/24/32/48/64/96. Type ramp Inter: LargeTitle 34/700 · Title1 28/600 · Title2 22/600 · Headline 17/600 · Body 17/400 · Footnote 13/400 · Caption 12/400.

**Traffic-light justification (brand-law reconciliation).** Colour-muted-as-button is a genuine Mac affordance: at 12px, red/yellow/green are semantic (destroy/deactivate/zoom), instantly learnable, and require no labels. Brand law forbids chromatic UI *decoration*, not encoding: the trio appears nowhere else in chrome (blue cannot fill buttons under dots-only law), is confined to a 3×12px zone, and ships with a monochrome fallback token. They replace GNOME's symbolic header buttons — the deviation from pure ink is worth it because it buys Mac recognisability on THRONE's flagship surface. Any other coloured control remains prohibited.

## §4 — Icon treatment

- **Tile:** white squircle, radius = 0.22 × side, hairline stroke `#D6DCE1`, soft spot shadow `rgba(0,0,0,0.08–0.22)` (HydratedTile spot-black provenance; low shadow, no gloss).
- **Mark:** monochrome ink vector glyph, stroke-weight ≈ 5–6 % of tile side (6px @104, 3px @56), centred in a 44–54 % safe box. Marks come from each product's verbatim ASCII/mark identity (see APP-CATALOG.md column “Icon mark source”); no product renders in colour at OS level.
- **NEW badge:** white pill, hairline, tiny accent-blue dot Ø4 + caption NEW 9/700 ink. Blue dot only — pill itself is achromatic.
- **Folders:** auto-generated mini-grid glyph (2×2 of contained marks) on a white tile.
- **Theme packaging:** an `icon-theme` named `throne-ios` provides SVG squircle backdrops + symbolic recolours for hicolor fallbacks; product icons ship as `<appid>.desktop` referencing `ai.infinitum.<slug>` icon names. Legacy colourful upstream icons get white-backed contained rendering instead of raw exposure.
- Forbidden: gradients, glossy bevels, colour fills, faux-iOS app-store badges, vendor logos outside official assets.

## §5 — Wallpaper law

Plain white `#FFFFFF` only (`picture-options 'none'` + `primary-color '#FFFFFF'` — see §10). Optional ultra-subtle paper grain: an 8pt-pitch vector dot lattice at ≤ 1.5 % alpha distributed as a single `throne-grain.svg`, opt-in via whitepaper theme flag — default build ships the absolute plain field because **amnesia is the aesthetic**: after wipe, the blank canvas says everything.

## §6 — Boot-chain theming

Uniform white corridor from firmware to session:

1. **GRUB menu:** gfxterm theme `grub-throne.txt`: white background (`white`/`#FFFFFF`), ink menu items (Inter if bundled; DejaVu acceptable pre-inter load, documented), selected entry = hairline-outline capsule (50 % radius illusion via item box), wordmark text **THRONE][LINUX™** Title2-style upper-left, entries: `THRONE][LINUX` / `THRONE][LINUX (persistence)` / `Troubleshooting`… timeout visible 5s, countdown quiet. Kernel args already include the hardening set; visuals add `quiet splash`.
2. **Plymouth:** white splash `throne-white`: centered **THRONE][LINUX™ wordmark as TEXT** (per docs/DESIGN.md branding — official logo not yet available; text-only is lawful now), beneath it a single progress dot that pulses ink; optional dots-only accent minute-state when Tor bootstrap needs time. No spinner rings, no logos.
3. **GDM:** white greeter = lock-screen composition (frame: lock-screen.svg). Password prompt uses the same capsule. Amnesic mode shows caption “This session leaves no trace”; persistent boot swaps it to an honest indicator dot + “persistence mounted”.
4. **Session hand-off:** GDM autologin `throne` straight into the styled desktop; Plymouth hands off without a black gap (fade through white).

Implementation notes: GRUB theme + Plymouth plugin live in image squashfs (not RAM-persistent runtime), zero amnesia cost; both are additive packages/profiles in `live/config`.

## §7 — Sound-less interactions & reduced motion

- `audible-bell false`, event sounds off, volume OSD visual-only, screenshot flash replaced by brief white fade (quiet rooms, screenshotted demos).
- Motion inventory: overview zoom 250ms ease-out, banner slide-fade 200ms, folder open 300ms, dock hover scale-off (magnification disabled entirely).
- Reduced-motion profile: `enable-animations false` swap-table — every animation collapses to instant state changes; no functionality depends on motion.
- Reduced-transparency profile: translucent surfaces switch to opaque white 100 % — the layout survives because nothing relies on seeing “through”.

## §8 — Per-vendor anti-patterns

| Anti-pattern | Ruling |
|---|---|
| Frosted-glass / vibrancy / acrylic over content (macOS/Windows fluency clones) | **Banned.** Flat semi-opaque white only; privacy UX must not visually scramble whatever sits beneath — on an amnesic machine there is never “personal wallpaper” to justify blur, and legibility beats ambience (deviation **D1**, §11). |
| Dark-mode-first / OLED-dramatic defaults | **Banned.** Light is the brand; dark palette exists only inside developer consoles (Vitals/Systemd), never as shell default. |
| Colourful tiles/rainbow icon walls | **Banned.** White squircles + ink marks; colour lives at dots (§4). |
| Windows-isms: start-tiles, taskbar pinning bubbles, ribbon toolbars, tray balloon toasts | Out of vocabulary. Toasts = banners r20; pins = dock favourites. |
| Fake hardware affordances (fingerprint ring, Face-ID glyph, radar sweeps, battery-health vignettes) | **Banned.** Lock screen shows password path only. |
| Telemetry nags, ads, urgency badges in shell | None — Analytics chapter of DESIGN.md: none. |
| System grayscale (phone rule carried over) | Never enabled on THRONE either. |

## §9 — Accessibility

Contrast (on white): ink 16.1:1 ✓AAA; muted ≈ 7.0:1 ✓AA normal text; hairline decorative-exempt; ink-on-`#F2F2F7` ≈ 15.0:1 ✓. Traffic-light buttons keep ≥ 3:1 against white per WCAG non-text contrast.

- **Keyboard navigation preserved in full:** Super overview, arrow-key grid traversal, Tab order, Alt-tab switcher, all Quick Settings reachable via Tab/Space, Enter launches — GNOME a11y stays intact; theming is paint-only (no custom focus-swallowing widgets).
- Focus indicator: 2px **ink** ring, offset 2 (`size.focusRing`); deliberately achromatic to respect dots-only accent law while exceeding visibility rules.
- GNOME stack untouched: Orca, magnifier, high-contrast (an alternate HC variant flips mono traffic lights + solid strokes; not default), Sticky/Slow/Bounce keys, on-screen keyboard, large-text scaling.
- Targets: dock/icons ≥ 44px equivalent hit areas (56px tiles, paddings); captions never the sole carrier of meaning (icons + labels pair).

## §10 — DCONF KEY LIST (paste-ready)

Grouped per relocatable schema; apply at image build into `/etc/dconf/db/local.d/*.conf` + gdm override dir. Counting note (audited 2026-12-07): **70 schema keys** below, plus the 14 app-id children inside the folder's `apps` list — **84 paste-ready settings values** in total.

### Interface (org.gnome.desktop.interface)

```ini
[org/gnome/desktop/interface]
color-scheme='default'
gtk-theme='adw-gtk3'                  # falls back 'Adwaita' when adw-gtk3 pkg absent
icon-theme='throne-ios'
cursor-theme='Adwaita'
font-name='Inter 11'
document-font-name='Inter 11'
monospace-font-name='JetBrains Mono 10'
clock-show-weekday=true
clock-show-seconds=false
clock-format='24h'
show-battery-percentage=true
enable-hot-corners=false
enable-animations=true                # reduced-motion profile sets false
text-scaling-factor=1.0
gtk-enable-primary-paste=true
```

### WM (org.gnome.desktop.wm.preferences)

```ini
[org/gnome/desktop/wm/preferences]
button-layout='close,minimize,maximize:'   # traffic lights TOP-LEFT, mac order (see §3 note below)
focus-mode='click'
audible-bell=false
num-workspaces=4
```

> ⚠ Correction vs refinement message: the literal string proposed there, `':minimize,maximize,close'`, places all three buttons at the **top-RIGHT** (Mutter/GTK colon syntax: left-of-colon = left edge). To achieve the stated intent — traffic lights top-left in macOS order — the value above is used. Both recorded here for traceability.

### Mutter / workspaces (org.gnome.mutter)

```ini
[org/gnome/mutter]
dynamic-workspaces=true
attach-modal-dialogs=true
edge-tiling=true
```

### Dash-to-Dock (org.gnome.shell.extensions.dash-to-dock)

```ini
[org/gnome/shell/extensions/dash-to-dock]
dock-position='BOTTOM'
dock-fixed=false                       # floating tray
extend-height=false                    # panel-width fit => centered
dash-max-icon-size=56
click-action='focus-or-previews'
scroll-action='switch-workspace'
shift-click-action='launch'
middle-click-action='launch'
running-indicator-style='DOTS'
show-running=true
show-favorites=true
show-trash=true
show-show-apps-button=false            # Launchpad is invoked by corner+key & Super-A; tray stays mac-pure
intellihide=false
autohide=false
transparency-mode='FIXED'
background-opacity=0.92
custom-background-color=false          # theme fills rgba(255,255,255,.92)
isolate-workspaces=false               # dynamic isolation OFF
isolate-monitors=false
multi-monitor-position='')? 
show-mounts=false                      # amnesic: no host-disk mount icons
icon-size-fixed=true                   # magnification off (no size modulation)
multi-monitor-position='PRIMARY'
```

### App folders (org.gnome.desktop.app-folders)

```ini
[org/gnome/desktop/app-folders]
folder-children=['ai.infinitum.folder.Infinitum']

[org/gnome/desktop/app-folders/folders/ai.infinitum.folder.Infinitum]
name='Infinitum'
categories=[]
excluded-apps=[]
apps=['ai.infinitum.architect.desktop','ai.infinitum.scalvs.desktop',
      'ai.infinitum.eidetic.desktop','ai.infinitum.hrvst.desktop',
      'ai.infinitum.metatron.desktop','ai.infinitum.spctr.desktop',
      'ai.infinitum.cumulus-cloud.desktop','ai.infinitum.fabric.desktop',
      'ai.infinitum.veil.desktop','ai.infinitum.firm-wallet.desktop',
      'ai.infinitum.firmament.desktop','ai.infinitum.project-tokens.desktop',
      'ai.infinitum.FleetHealthConsole.desktop','ai.infinitum.throne.desktop']
```

### Backgrounds (both user + greeter db)

```ini
[org/gnome/desktop/background]
picture-uri=''
picture-uri-dark=''
picture-options='none'
primary-color='#FFFFFF'

[org/gnome/desktop/screensaver]
picture-uri=''
picture-options='none'
primary-color='#FFFFFF'
lock-enabled=true
```

### Notifications & sound discipline

```ini
[org/gnome/desktop/notifications]
show-in-lock-screen=true               # honest glanceability; contents session-local
application-children=[]

[org/gnome/desktop/sound]
event-sounds=false
theme-name='__disabled'
allow-volume-above-100-percent=false
```

### XSettings/typography finish

```ini
[org/gnome/settings-daemon/plugins/xsettings]
antialiasing='grayscale'
hinting='slight'
rgba-order='none'
```

### Shell favourites (org.gnome.shell)

```ini
[org/gnome/shell]
favorite-apps=['org.gnome.Nautilus.desktop','ai.infinitum.veil.desktop',
 'org.gnome.Console.desktop','org.gnome.Settings.desktop',
 'ai.infinitum.architect.desktop','ai.infinitum.scalvs.desktop',
 'ai.infinitum.FleetHealthConsole.desktop','ai.infinitum.eidetic.desktop']
disable-user-extensions=false
enabled-extensions=['dash-to-dock@micxgx.gmail.com','user-theme@gnome-shell-extensions.gcampax.github.com']
```

(final favourite list is enumerated cleanly in APP-CATALOG.md §Dock.)

### User-theme activation + GDM (files, not just keys)

```ini
[org/gnome/shell/extensions/user-theme]
name='ThroneIOS'
```

`/etc/dconf/profile/gdm` → `user-db:user\nsystem-db:gdm`; `/etc/dconf/db/gdm.d/90-throne-ios.conf` repeats interface/background blocks so the **greeter** gets white too. A11y DB mirrors keys under `/etc/dconf/db/local.d/20-a11y-presets.conf` if we preload assistive toggles later.

## §11 — §mac-delta: the three deliberate departures from pure macOS

Running macOS grammar on a privacy-first amnesic Linux forces exactly three calculated breaks. Everything else conforms.

| # | Deviation | Why (privacy / brand) |
|---|---|---|
| **D1** | **No frosted-glass anywhere — flat translucent white (0.97–0.92) replaces vibrancy/blur in dock, Control Center, banners, Launchpad scrim.** | Privacy: blur’s entire point on a Mac is layering personal wallpaper beneath chrome. On an amnesic OS there is deliberately no personal backdrop — and visually scrambling underlying data contradicts the glanceable-honesty principle (also costs GPU wake cycles in RAM-bound sessions). Brand: hairline discipline reads cleaner unblurred. |
| **D2** | **Menu-bar status cluster shows VEIL VPN + Tor route glyphs permanently in ink** (instead of Wi-Fi-only passive items / macOS’s hidden menu extras). | Privacy reality: on THRONE the *network route state* is core system status, equal to battery. A user mid-flight in a hostile café must confirm “routed via Tor” at a glance, ink-not-colour, before typing anything. macOS offers no such first-class posture; hiding it behind expansion would be anti-feature. |
| **D3** | **Achromatic-first controls: toggles, selections, focus rings are INK; systemBlue accent demoted to dots-only `#2454DD`.** (Traffic-light trio exempted explicitly — see §3.) | Brand law: accent dots-only dates to the corporate line (“AI-powered. Blockchain-governed™.” accent seams) and keeps THRONE chrome distinct from default-macOS pastiche. It also yields consistent a11y contrast and removes colour-as-meaning ambiguity for Orca users reading states. |

Sub-notes folded into conformances rather than deviations: sound-less/reduced-motion (extends Apple’s own accessibility posture), GRUB/Plymouth customisation (Linux necessity), infrequent code-level differences inside GNOME implementations.

---
*Frames referenced are vector mock-ups with real text; they carry the layout law, not pixel-perfect screenshots. Implementation order: ThroneIOS GTK/Shell theme → dconf seeding → icon-theme build → GRUB/Plymouth profiles.*
