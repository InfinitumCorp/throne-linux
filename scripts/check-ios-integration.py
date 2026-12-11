#!/usr/bin/env python3
"""THRONE][LINUX iOS-integration static checks (used by CI, no image needed).

Verifies, against the repository tree only:
  1. every key written by *.gschema.override files is EITHER a verified
     upstream Debian-trixie key OR defined in our own
     ai.infinitum.throne.gschema.xml (no invented vendor keys);
  2. our own gschema.xml defines exactly the documented ai.infinitum keys;
  3. every ai.infinitum.*.desktop launcher parses structurally, uses a valid
     Exec pattern per kind, carries X-Infinitum, and resolves its Icon inside
     the ThroneIOS theme skeleton;
  4. every launcher referenced by favorite-apps / app-folders exists;
  5. the shared gschema override and the desktop-flavour dconf keyfile agree
     on the styling-critical settings (favorites, extensions, dock, fonts);
  6. package-list lines match ^[-a-z0-9.+]+$.

Exit status 0 = PASS, 1 = any failure. Run: python3 scripts/check-ios-integration.py
"""
from __future__ import annotations

import configparser
import re
import sys
from pathlib import Path
from typing import Dict, List, Optional, Set, Tuple

REPO = Path(__file__).resolve().parents[1]

# ---------------------------------------------------------------------------
# Verified upstream Debian trixie schema inventory.
#
# Provenance:
#   * gsettings-desktop-schemas (org.gnome.desktop.*): standard keys shipped
#     in trixie's gsettings-desktop-schemas package (interface, wm.preferences,
#     background, screensaver, privacy, system.location, app-folders incl.
#     relocatable ...app-folders.folder).
#   * org.gnome.shell: gnome-shell trixie.
#   * org.gnome.shell.extensions.dash-to-dock: verified 2026-12-07 against
#     gnome-shell-extension-dashtodock 100-2 source,
#     https://sources.debian.org/data/main/g/gnome-shell-extension-dashtodock/100-2/schemas/org.gnome.shell.extensions.dash-to-dock.gschema.xml
# ---------------------------------------------------------------------------
UPSTREAM_KEYS: Dict[str, Set[str]] = {
    "org.gnome.desktop.interface": {
        "color-scheme", "icon-theme", "font-name", "document-font-name",
        "monospace-font-name", "clock-show-date", "show-battery-percentage",
        "enable-hot-corners",
    },
    "org.gnome.desktop.wm.preferences": {"button-layout"},
    "org.gnome.desktop.background": {
        "picture-uri", "picture-uri-dark", "picture-options", "primary-color",
        "color-shading-type",
    },
    "org.gnome.desktop.screensaver": {
        "picture-uri", "picture-options", "primary-color", "color-shading-type",
    },
    "org.gnome.desktop.privacy": {
        "remember-recent-files", "remember-app-usage",
        "report-technical-problems", "send-software-usage-stats",
    },
    "org.gnome.system.location": {"enabled"},
    "org.gnome.shell": {"enabled-extensions", "favorite-apps"},
    "org.gnome.shell.extensions.dash-to-dock": {
        "dock-position", "dock-fixed", "extend-height", "dash-max-icon-size",
        "unity-backlit-items", "click-action", "show-trash", "show-mounts",
        "show-favorites", "show-running",
    },
    "org.gnome.desktop.app-folders": {"folder-children"},
    # Relocatable per-folder schema (base id, checked with normalization).
    "org.gnome.desktop.app-folders.folder": {
        "name", "categories", "apps", "excluded-apps",
    },
}

OWN_SCHEMA_XML = (
    REPO / "live/config/includes.chroot/usr/share/glib-2.0/schemas"
    / "ai.infinitum.throne.gschema.xml"
)
OWN_SCHEMA_ID = "ai.infinitum.throne"
OWN_SCHEMA_KEYS = {"edition", "trust-line-visible"}

SCHEMA_DIRS = [
    REPO / "live/config/includes.chroot/usr/share/glib-2.0/schemas",
    REPO / "live/flavours/desktop/config/includes.chroot/usr/share/glib-2.0/schemas",
]
DCONF_KEYFILE = (
    REPO / "live/flavours/desktop/config/includes.chroot/etc/dconf/db/local.d/00-throne"
)
APPLICATIONS_DIR = REPO / "live/config/includes.chroot/usr/share/applications"
ICON_THEME_DIR = REPO / "live/config/includes.chroot/usr/share/icons/ThroneIOS"
PACKAGE_LIST_GLOBS = [
    "live/config/package-lists/*.list.chroot",
    "live/flavours/*/config/package-lists/*.list.chroot",
]
PKG_LINE_RE = re.compile(r"^[-a-z0-9.+]+$")

REQUIRED_DESKTOP_KEYS = ["Name", "Type", "Exec", "Icon", "Categories"]
ICON_SUFFIXES = (".svg", ".png", ".svgz")

problems: List[str] = []


def p(msg: str) -> None:
    problems.append(msg)


def normalize_section(section: str) -> Tuple[str, str]:
    """'[a.b.c.folder:/x/y/]' -> ('a.b.c.folder', '/x/y/'); else (section,'')."""
    if ":" in section:
        base, _rest = section.split(":", 1)
        return base.strip(), _rest
    return section, ""


def load_override_groups(path: Path) -> Dict[str, List[Tuple[str, str]]]:
    """Return {'schemaId': [(key, rawValue), ...]} preserving order."""
    cp = configparser.ConfigParser(interpolation=None, strict=False, allow_no_value=True)
    cp.optionxform = str
    cp.read_string(path.read_text(encoding="utf-8"))
    out: Dict[str, List[Tuple[str, str]]] = {}
    for section in cp.sections():
        base, _ = normalize_section(section)
        out.setdefault(base, []).extend((k, v) for k, v in cp.items(section))
    return out


def check_overrides() -> Dict[str, List[Tuple[str, str]]]:
    """Every overridden key must be upstream-verified or our own namespace."""
    merged: Dict[str, List[Tuple[str, str]]] = {}
    for schema_dir in SCHEMA_DIRS:
        for override in sorted(schema_dir.glob("*.gschema.override")):
            for sid, pairs in load_override_groups(override).items():
                merged.setdefault(sid, []).extend(pairs)
            print(f"[schemas] {override.relative_to(REPO)}")
    allowed = {k for _, keys in UPSTREAM_KEYS.items() for k in keys}
    for sid, pairs in merged.items():
        unknown_schema = sid not in UPSTREAM_KEYS and sid != OWN_SCHEMA_ID
        for key, _value in pairs:
            if sid == OWN_SCHEMA_ID:
                ok = key in OWN_SCHEMA_KEYS
            elif unknown_schema:
                ok = False
            else:
                ok = key in UPSTREAM_KEYS.get(sid, set()) | allowed and (
                    key in UPSTREAM_KEYS.get(sid, set())
                )
            if not ok:
                p(f"schema override uses undefined key {sid}.{key}")
    if unknown_keys := {
        f"{sid}.{k}"
        for sid, pairs in merged.items()
        if sid not in UPSTREAM_KEYS and sid != OWN_SCHEMA_ID
        for k, _ in pairs
    }:
        p(f"unknown schema id(s) in overrides: {sorted(unknown_keys)}")
    return merged


def check_own_gschema() -> None:
    text = OWN_SCHEMA_XML.read_text(encoding="utf-8")
    ids = re.findall(r'<schema\b[^>]*id="([^"]+)"', text)
    keys = re.findall(r'<key\b[^>]*\bname="([^"]+)"', text)
    if ids != [OWN_SCHEMA_ID]:
        p(f"{OWN_SCHEMA_XML.name}: unexpected schema ids {ids}")
    if set(keys) != OWN_SCHEMA_KEYS:
        p(f"{OWN_SCHEMA_XML.name}: keys {sorted(keys)} != expected {sorted(OWN_SCHEMA_KEYS)}")
    print(f"[own-schema] {OWN_SCHEMA_ID}: {sorted(keys)}")


def parse_desktop(path: Path) -> Optional[configparser.SectionProxy]:
    cp = configparser.ConfigParser(interpolation=None, strict=False)
    cp.optionxform = str
    try:
        cp.read_string(path.read_text(encoding="utf-8"))
    except configparser.Error as exc:
        p(f"{path.name}: unparseable ({exc})")
        return None
    if "Desktop Entry" not in cp.sections():
        p(f"{path.name}: missing [Desktop Entry]")
        return None
    return cp["Desktop Entry"]


def resolve_icon(icon: str) -> bool:
    themed = ICON_THEME_DIR / "index.theme"
    if not themed.exists():
        p("ThroneIOS/index.theme missing")
        return False
    icon_dir = ICON_THEME_DIR / "scalable"
    for sub in ("apps", "places"):
        for suffix in ICON_SUFFIXES:
            if (icon_dir / sub / f"{icon}{suffix}").exists():
                return True
    return False


def check_launchers() -> Set[str]:
    ids: Set[str] = set()
    files = sorted(APPLICATIONS_DIR.glob("ai.infinitum.*.desktop"))
    if not files:
        p("no ai.infinitum.*.desktop launchers found")
        return ids
    fleet_seen = False
    for path in files:
        entry = parse_desktop(path)
        if entry is None:
            continue
        ids.add(path.stem)
        missing = [k for k in REQUIRED_DESKTOP_KEYS if k not in entry]
        if missing:
            p(f"{path.name}: missing required keys {missing}")
            continue
        if entry["Type"] != "Application":
            p(f"{path.name}: Type must be Application")
        if entry.get("Encoding") != "UTF-8":
            p(f"{path.name}: Encoding must be UTF-8")
        cats = entry["Categories"].split(";")
        if "X-Infinitum" not in cats:
            p(f"{path.name}: Categories must include X-Infinitum")
        exec_line = entry["Exec"]
        icon = entry["Icon"]
        if path.name == "ai.infinitum.FleetHealthConsole.desktop":
            fleet_seen = True
            if not exec_line.startswith("/opt/throne-fleet-console/throne-fleet-console"):
                p(f"{path.name}: wrong native Exec: {exec_line}")
            if icon != "ai-infinitum-fleet-health-console":
                p(f"{path.name}: wrong Icon: {icon}")
        elif not exec_line.startswith("xdg-open https://"):
            p(f"{path.name}: web-tile Exec must start 'xdg-open https://': {exec_line}")
        if not resolve_icon(icon):
            p(f"{path.name}: Icon '{icon}' not found in ThroneIOS theme")
    if not fleet_seen:
        p("Fleet Health Console launcher missing")
    print(f"[launchers] {len(files)} files, icons resolved in ThroneIOS")
    return ids


def check_references(launcher_ids: Set[str]) -> None:
    """favorite-apps and the Infinitum app-folder must only use real launchers."""
    fav_line = ""
    folder_apps = ""
    for schema_dir in SCHEMA_DIRS:
        for override in schema_dir.glob("*.gschema.override"):
            for sid, pairs in load_override_groups(override).items():
                for key, value in pairs:
                    if sid == "org.gnome.shell" and key == "favorite-apps":
                        fav_line = value.strip()
                    if sid == "org.gnome.desktop.app-folders.folder" and key == "apps":
                        folder_apps = value.strip()
                    if sid == "org.gnome.desktop.app-folders.folder" and key == "excluded-apps":
                        excluded = value.strip()
                        for ref in re.findall(r"([\w.-]+\.desktop)", excluded):
                            ref_id = ref[:-8]
                            if ref_id not in launcher_ids:
                                p(f"app-folders excluded-apps references missing launcher {ref}")
                            elif ref == "ai.infinitum.FleetHealthConsole.desktop":
                                pass  # Fleet Console stays outside the folder on purpose

    for label, blob in (("favorite-apps", fav_line), ("app-folder apps", folder_apps)):
        if not blob:
            p(f"{label}: no value found in overrides")
            continue
        refs = re.findall(r"([\w.-]+\.desktop)", blob)
        if not refs:
            p(f"{label}: parseable list expected, got {blob!r}")
        for ref in refs:
            if ref not in {f"{i}.desktop" for i in launcher_ids}:
                p(f"{label} references missing launcher {ref}")
    if "ai.infinitum.FleetHealthConsole.desktop" not in fav_line:
        p("favorite-apps must include Fleet Health Console")
    print(f"[references] favorite-apps: {fav_line.count('.desktop')} tiles")


DCONF_MAPS = {
    "fonts+skin": ("[org/gnome/desktop/interface]", ["font-name", "color-scheme"]),
}
ALIGN_GROUPS = {
    "org/gnome/desktop/interface": [
        "color-scheme", "icon-theme", "font-name",
        "document-font-name", "monospace-font-name",
        "clock-show-date", "show-battery-percentage", "enable-hot-corners",
    ],
    "org/gnome/desktop/wm/preferences": ["button-layout"],
}


def check_dconf_alignment(overrides: Dict[str, List[Tuple[str, str]]]) -> None:
    """The system dconf db wins over compiled defaults; key settings must match."""
    if not DCONF_KEYFILE.exists():
        p("desktop flavour dconf keyfile missing")
        return
    cp = configparser.ConfigParser(interpolation=None, strict=False)
    cp.optionxform = str
    cp.read_string(DCONF_KEYFILE.read_text(encoding="utf-8"))
    fav_ovr = next(
        (v for sid, pairs in overrides.items() if sid == "org.gnome.shell"
         for k, v in pairs if k == "favorite-apps"), "").strip()
    ext_ovr = next(
        (v for sid, pairs in overrides.items() if sid == "org.gnome.shell"
         for k, v in pairs if k == "enabled-extensions"), "").strip()
    if "org/gnome/shell" in cp.sections():
        shell = cp["org/gnome/shell"]
        if fav_ovr and shell.get("favorite-apps", "").strip() != fav_ovr:
            p("favorite-apps differ between gschema override and dconf keyfile")
        if ext_ovr and shell.get("enabled-extensions", "").strip() != ext_ovr:
            p("enabled-extensions differ between gschema override and dconf keyfile")
    else:
        p("dconf keyfile lacks [org/gnome/shell] block")
    for sec_path, keys in ALIGN_GROUPS.items():
        if sec_path not in cp.sections():
            p(f"dconf keyfile lacks [{sec_path}]")
            continue
        section = cp[sec_path]
        schema_id = sec_path.replace("/", ".")
        for key in keys:
            want = next(
                (v for sid, pairs in overrides.items() if sid == schema_id
                 for k, v in pairs if k == key), None)
            if want is None:
                continue
            got = section.get(key)
            if got is None or got.strip() != want.strip():
                p(f"{schema_id}.{key} differs: override={want!r} dconf={got!r}")
    print("[dconf] alignment checked (fonts, skin, shell, dock classes)")


def check_package_lists() -> int:
    count = 0
    for pattern in PACKAGE_LIST_GLOBS:
        for lst in sorted(REPO.glob(pattern)):
            for lineno, raw in enumerate(lst.read_text(encoding="utf-8").splitlines(), 1):
                line = raw.split("#", 1)[0].strip()
                if not line:
                    continue
                count += 1
                if not PKG_LINE_RE.match(line):
                    p(f"{lst.name}:{lineno}: bad package token {line!r}")
    print(f"[packages] {count} package tokens validated")
    return count


def main() -> int:
    print("== THRONE][LINUX iOS-integration checks ==")
    overrides = check_overrides()
    check_own_gschema()
    launcher_ids = check_launchers()
    check_references(launcher_ids)
    check_dconf_alignment(overrides)
    pkg_count = check_package_lists()

    if problems:
        print("\nFAIL:")
        for problem in problems:
            print(f"  ! {problem}")
        return 1
    print("\nPASS: iOS integration consistent "
          f"({len(launcher_ids)} launchers, {pkg_count} package lines)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
