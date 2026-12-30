"""Install dotfiles from three layers: base, then a style, then a screen layout.

Each layer holds packages that mirror $HOME. Later layers win.

- KDE settings (.config in SETTINGS packages) are merged key by key into private
  local files, because Plasma rewrites them and mixes looks with behaviour.
- .toml files are joined in layer order.
- Everything else is a symlink to the last layer that has it.

Run it through install.sh.
"""
import argparse
from collections import defaultdict
from configparser import ConfigParser
from datetime import datetime
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import sys
from tempfile import NamedTemporaryFile
from uuid import UUID, uuid4
from xml.dom import minidom

REPO = Path(__file__).resolve().parent
HOME = Path.home()
CONFIG = HOME / ".config"
DATA = HOME / ".local/share"
CHOICES = CONFIG / "dotfiles.ini"
STATE = HOME / ".local/state/dotfiles/applied.json"
BACKUP = HOME / ".dotfiles-backup" / datetime.now().strftime("%Y%m%d-%H%M%S")
SETTINGS = {"kde", "peetmail"}
PANELS = "plasma-org.kde.plasma.desktop-appletsrc"
NOT_PACKAGES = {"login", "screens", "setup"}
# Plasma keeps these in memory and writes them back over ours when it exits.
HELD_BY_PLASMA = {PANELS, "plasmashellrc", "kglobalshortcutsrc"}
PLACEHOLDER = re.compile(r"@([A-Z][A-Z0-9_]*)@")


def read_ini(path):
    parser = ConfigParser(interpolation=None, delimiters=("=",), strict=False)
    parser.optionxform = str
    parser.read(path)
    return parser


# KDE settings: {group header: {key: value}}. ConfigParser can't write these files
# back unchanged, so edits work on the original text.

def parse(text):
    result, group = {}, None
    for line in text.splitlines():
        if line.startswith("["):
            group = result.setdefault(line.strip(), {})
        elif "=" in line and not line.startswith("#") and group is not None:
            key, value = line.split("=", 1)
            group[key] = value
    return result


def edit(text, wanted, unwanted=None):
    """Set the wanted keys, delete the unwanted ones and leave the rest alone."""
    unwanted = unwanted or {}
    left = {header: dict(keys) for header, keys in wanted.items()}
    if text and not text.endswith("\n"):
        text += "\n"
    blocks = re.split(r"(?=^\[)", text, flags=re.M)
    last = {block.split("\n", 1)[0].strip(): n for n, block in enumerate(blocks)}
    out = []
    for n, block in enumerate(blocks):
        header, _, body = block.partition("\n")
        header = header.strip()
        if header not in wanted and header not in unwanted:
            out.append(block)
            continue
        lines, removed = [], False
        for line in body.splitlines():
            key = line.split("=", 1)[0]
            if "=" in line and key in wanted.get(header, {}):
                line = f"{key}={wanted[header][key]}"
                left[header].pop(key, None)
            elif "=" in line and key in unwanted.get(header, {}):
                removed = True
                continue
            lines.append(line)
        if last[header] == n and left.get(header):
            tail = []
            while lines and not lines[-1]:
                tail.append(lines.pop())
            lines += [f"{k}={v}" for k, v in left.pop(header).items()] + tail
        if removed and not any(lines):
            continue
        out.append("\n".join([header, *lines]) + "\n")
    text = "".join(out)
    for header, keys in left.items():
        if keys and header not in last:
            text = (text.rstrip("\n") + "\n\n" if text.strip() else "")
            text += "\n".join([header, *(f"{k}={v}" for k, v in keys.items())]) + "\n"
    return text


def layers(style, screens):
    stack = [REPO / "base", REPO / "styles" / style, REPO / "screens" / screens]
    # A style can adjust the panels of one screen layout.
    extra = REPO / "styles" / style / "screens" / screens
    return [*stack, extra] if extra.is_dir() else stack


def names(folder):
    return sorted(p.name for p in (REPO / folder).iterdir() if p.is_dir())


def packages(stack):
    return sorted({p.name for layer in stack for p in layer.iterdir()
                   if p.is_dir() and p.name not in NOT_PACKAGES})


def sources(stack, package):
    """Each path under $HOME that the package manages, with its files in layer order."""
    found = defaultdict(list)
    for layer in stack:
        top = layer / package
        for folder, dirs, files in os.walk(top):
            folder = Path(folder)
            if ".link-whole-dir" in files:
                # KPackage rejects files that link outside the package.
                found[folder.relative_to(top)].append(folder)
                dirs.clear()
                continue
            for name in files:
                found[(folder / name).relative_to(top)].append(folder / name)
    return dict(sorted(found.items()))


def is_settings(package, rel):
    return package in SETTINGS and rel.parts[0] == ".config"


def outputs(screens):
    """Placeholder names and display UUIDs, from left to right."""
    wanted = [(name.upper(), int(rank)) for name, rank in
              read_ini(REPO / "screens" / screens / "screens.ini")["Screens"].items()]
    if os.getenv("PLASMA_OUTPUTS"):
        ids = os.environ["PLASMA_OUTPUTS"].split(",")
    else:
        data = {item["name"]: item["data"] for item in
                json.loads((CONFIG / "kwinoutputconfig.json").read_text())}
        found = set()
        # KWin stores every previous setup. Plasma numbers screens by priority.
        for setup in data["setups"]:
            active = sorted((o for o in setup["outputs"] if o["enabled"]),
                            key=lambda o: o["position"]["x"])
            if [o["priority"] for o in active] == [rank for _, rank in wanted]:
                found.add(tuple(data["outputs"][o["outputIndex"]]["uuid"] for o in active))
        if len(found) != 1:
            order = ", ".join(f"{name.lower()} {rank}" for name, rank in wanted)
            raise ValueError(f"The '{screens}' layout needs display priorities {order}. Set them, "
                             "or set PLASMA_OUTPUTS to the display UUIDs from left to right")
        ids = found.pop()
    ids = [str(UUID(i)) for i in ids]
    if len(ids) != len(wanted) or len(set(ids)) != len(ids):
        raise ValueError(f"The '{screens}' layout needs {len(wanted)} different display UUIDs")
    return {name: uid for (name, _), uid in zip(wanted, ids)}


def values(style, screens):
    """What the placeholders in the settings stand for on this account."""
    activity = os.getenv("PLASMA_ACTIVITY")
    if not activity:
        activities = read_ini(CONFIG / "kactivitymanagerdrc")["activities"]
        if len(activities) != 1:
            raise ValueError("Set PLASMA_ACTIVITY to the desired activity UUID")
        activity = next(iter(activities))
    result = {"ACTIVITY": str(UUID(activity)), "HOME_URL": HOME.as_uri(), **outputs(screens)}
    kwin = read_ini(CONFIG / "kwinrc")
    for n in range(1, 5):
        uid = kwin.get("Desktops", f"Id_{n}", fallback=None)
        result[f"DESKTOP_{n}"] = str(UUID(uid) if uid else uuid4())
    look = read_ini(REPO / "styles" / style / "style.ini")
    if look.has_section(f"Wallpaper {screens}"):
        for name, path in look[f"Wallpaper {screens}"].items():
            result["WALLPAPER_" + name.upper()] = (HOME / path).as_uri()
    return result


def combine(files, replacements):
    """Merge the layers. Also say which file each key came from."""
    merged, owner = {}, {}

    def fill(text):
        return PLACEHOLDER.sub(lambda m: replacements[m[1]], text)

    for file in files:
        for header, keys in parse(file.read_text()).items():
            for key, value in keys.items():
                # A style without a wallpaper leaves it to Plasma.
                if any(n.startswith("WALLPAPER_") and n not in replacements
                       for n in PLACEHOLDER.findall(value)):
                    continue
                merged.setdefault(fill(header), {})[key] = fill(value)
                owner[fill(header), key] = (file, header, value)
    return merged, owner


def defaults(name):
    """KDE leaves out keys that match these, so a missing key can still be right."""
    result = {}
    for folder in (Path("/etc/xdg"), CONFIG / "kdedefaults"):
        if (folder / name).is_file():
            for header, keys in parse((folder / name).read_text()).items():
                result.setdefault(header, {}).update(keys)
    return result


def differences(rel, wanted, current):
    fallback = defaults(rel.name)
    for header, keys in wanted.items():
        for key, value in keys.items():
            here = current.get(header, {}).get(key, fallback.get(header, {}).get(key))
            if here != value:
                yield header, key, here


def same_panels(wanted, current):
    """Panel numbers only mean something within one layout, so never mix two."""
    def widgets(groups):
        return {h: k["plugin"] for h, k in groups.items() if "plugin" in k}

    def tops(groups):
        return {m[0] for h in groups if (m := re.match(r"\[Containments\]\[\d+\]", h))}

    here = widgets(current)
    return tops(wanted) == tops(current) and all(here.get(h) == p for h, p in widgets(wanted).items())


def settings_text(rel, wanted, previous):
    """The file as it should be, starting from the local one."""
    dest = HOME / rel
    text = dest.read_text() if dest.is_file() else ""
    current = parse(text)
    if rel.name == PANELS and not same_panels(wanted, current):
        return edit("", wanted)
    # Remove what an earlier style set, unless it has been changed by hand since.
    stale = {header: {k for k, v in keys.items()
                      if k not in wanted.get(header, {}) and current.get(header, {}).get(k) == v}
             for header, keys in previous.items()}
    if rel.name == "kwinrc":
        # Tiles for displays that are no longer connected.
        for header, keys in current.items():
            if header.startswith("[Tiling]") and header not in wanted:
                stale[header] = set(keys)
    changed = defaultdict(dict)
    for header, key, _ in differences(rel, wanted, current):
        changed[header][key] = wanted[header][key]
    stale = {header: keys for header, keys in stale.items() if keys}
    return edit(text, changed, stale) if changed or stale else text


class Installer:
    def __init__(self, mode, stack, replacements, state):
        self.mode, self.stack, self.replacements, self.state = mode, stack, replacements, state
        self.held = []
        runtime = Path(os.getenv("XDG_RUNTIME_DIR", "/nonexistent"))
        self.busy = HELD_BY_PLASMA if any(runtime.glob("wayland-[0-9]*")) else set()

    def backup(self, dest):
        saved = BACKUP / dest.relative_to(HOME)
        print(f"backup   {dest.relative_to(HOME)} -> {saved}")
        saved.parent.mkdir(parents=True, exist_ok=True)
        if dest.is_dir() and not dest.is_symlink():
            shutil.copytree(dest, saved, symlinks=True)
        else:
            shutil.copy2(dest, saved, follow_symlinks=False)

    def ours(self, dest):
        return dest.is_symlink() and Path(os.readlink(dest)).is_relative_to(REPO)

    def link(self, rel, src):
        dest = HOME / rel
        if dest.is_symlink() and os.readlink(dest) == str(src):
            print("linked  " if self.mode == "status" else "ok      ", rel)
            return
        exists = dest.exists() or dest.is_symlink()
        if self.mode == "status":
            print("UNLINKED" if exists else "missing ", rel)
            return
        if self.mode == "dry-run":
            print("would link", rel)
            return
        if exists and not self.ours(dest):
            self.backup(dest)
        dest.parent.mkdir(parents=True, exist_ok=True)
        # Swap it in, so there is no moment without the file.
        tmp = dest.with_name(f".dotfiles-tmp.{os.getpid()}.{dest.name}")
        tmp.symlink_to(src)
        if dest.is_dir() and not dest.is_symlink():
            shutil.rmtree(dest)
        os.replace(tmp, dest)
        print("link    ", rel)

    def write(self, dest, text):
        """Write a private local file. Returns False if it has to wait."""
        rel = dest.relative_to(HOME)
        if not dest.is_symlink() and dest.is_file() and dest.read_text() == text:
            print("current ", rel)
            return True
        if self.mode == "status":
            print("differs " if dest.exists() else "missing ", rel)
            return True
        if dest.name in self.busy:
            print("waiting ", rel)
            self.held.append(rel)
            return False
        if self.mode == "dry-run":
            print("would write", rel)
            return True
        if dest.exists():
            self.backup(dest)
        dest.parent.mkdir(parents=True, exist_ok=True)
        with NamedTemporaryFile(mode="w", dir=dest.parent, delete=False) as tmp:
            tmp.write(text)
        os.replace(tmp.name, dest)
        print("write   ", rel)
        return True

    def report(self, rel, wanted, owner):
        dest = HOME / rel
        if not dest.is_file():
            print("missing ", rel)
            return
        found = list(differences(rel, wanted, parse(dest.read_text())))
        print("differs " if found else "current ", rel)
        for header, key, here in found:
            file, _, _ = owner[header, key]
            print(f"           {header} {key}: {'unset' if here is None else here} here, "
                  f"{wanted[header][key]} in {file.relative_to(REPO)}")

    def package(self, package):
        print(f"[{package}]")
        files = sources(self.stack, package)
        before = self.state.get(package, {})
        after = {"links": [], "settings": {}}
        for rel, found in files.items():
            if is_settings(package, rel):
                wanted, owner = combine(found, self.replacements)
                previous = before.get("settings", {}).get(str(rel), {})
                if self.mode == "status":
                    self.report(rel, wanted, owner)
                elif not self.write(HOME / rel, settings_text(rel, wanted, previous)):
                    wanted = previous
                after["settings"][str(rel)] = wanted
            elif rel.suffix == ".toml":
                self.write(HOME / rel, "\n".join(f.read_text() for f in found))
            else:
                self.link(rel, found[-1])
                after["links"].append(str(rel))
        if self.mode == "status":
            return
        # Clear out what the last install put here and this one doesn't.
        for rel in before.get("links", []):
            if rel not in after["links"] and self.ours(HOME / rel):
                print("would unlink" if self.mode == "dry-run" else "unlink  ", rel)
                if self.mode == "install":
                    (HOME / rel).unlink()
        for rel, previous in before.get("settings", {}).items():
            if rel not in after["settings"] and (HOME / rel).is_file():
                if not self.write(HOME / rel, settings_text(Path(rel), {}, previous)):
                    after["settings"][rel] = previous
        self.state[package] = after

    def desktop_extras(self):
        """Local files that are generated, not merged."""
        runner = shlex.quote(str(HOME / ".local/libexec/krunner-projects.py"))
        self.write(DATA / "dbus-1/services/local.graphite.Projects.service",
                   f"[D-BUS Service]\nName=local.graphite.Projects\nExec=/usr/bin/python -I {runner}\n")
        panel = CONFIG / "graphite-panel.ini"
        if not panel.exists():
            self.write(panel, panel_defaults())
        places = DATA / "user-places.xbel"
        if places.is_file() and not places.is_symlink():
            self.write(places, project_places(places.read_text()))
        else:
            print("Skipping Places until KDE creates a local user-places.xbel", file=sys.stderr)


def capture(stack, chosen, replacements):
    """Copy settings changed on this machine back into the layer that owns them."""
    for package in chosen:
        for rel, found in sources(stack, package).items():
            dest = HOME / rel
            if not is_settings(package, rel) or not dest.is_file():
                continue
            wanted, owner = combine(found, replacements)
            current = parse(dest.read_text())
            if rel.name == PANELS and not same_panels(wanted, current):
                print("skipped ", rel, "(panels were added, removed or replaced)")
                continue
            for header, key, here in differences(rel, wanted, current):
                file, source_header, value = owner[header, key]
                where = f"{rel} {header} {key}"
                if here is None or PLACEHOLDER.search(value):
                    print("skipped ", where)
                    continue
                file.write_text(edit(file.read_text(), {source_header: {key: here}}))
                print(f"captured {where} -> {file.relative_to(REPO)}")


def panel_defaults():
    """One-time local defaults. Never send coordinates from the installer."""
    lines = ["[Monitor]"]
    route = Path("/proc/net/route")
    if route.exists():
        for row in route.read_text().splitlines()[1:]:
            device, destination, *_ = row.split()
            if destination == "00000000" and device.startswith(("en", "eth", "wl")):
                lines.append(f"Interface={device}")
                break
    cpu = Path("/proc/cpuinfo")
    if cpu.exists():
        match = re.search(r"^model name\s*:\s*(.+)", cpu.read_text(), re.M)
        if match:
            label = re.sub(r"^.*Intel.*Core.*? (i[3579]-\S+).*", r"Intel \1", match[1])
            lines.append("Processor=" + json.dumps(label, ensure_ascii=False))

    lines.extend(["", "[Weather]"])
    # The original standalone widget used literal values in a local QML file.
    legacy = DATA / "plasma/plasmoids/local.graphite.weather/contents/ui/Location.qml"
    if legacy.is_file():
        fields = dict(re.findall(r"property (?:string|real) (city|latitude|longitude): (.+)", legacy.read_text()))
        if fields.keys() >= {"city", "latitude", "longitude"}:
            for key in ("city", "latitude", "longitude"):
                lines.append(key.capitalize() + "=" + json.dumps(json.loads(fields[key]), ensure_ascii=False))
    return "\n".join(lines) + "\n"


def project_places(original):
    """Add missing local places after Home without replacing custom bookmarks."""
    doc = minidom.parseString(original)
    root = doc.documentElement
    entries = {node.getAttribute("href").rstrip("/"): node
               for node in root.childNodes if node.nodeName == "bookmark"}
    anchor = entries.get(HOME.as_uri())
    changed = False
    for label, folder, icon in (("Repositories", "src", "folder-code"),
                                ("Projects", "Projects", "folder-projects"),
                                ("Worktrees", "Projects/worktrees", "folder-git")):
        url = (HOME / folder).as_uri()
        if url in entries:
            anchor = entries[url]
            continue
        bookmark = doc.createElement("bookmark")
        bookmark.setAttribute("href", url)
        title = bookmark.appendChild(doc.createElement("title"))
        title.appendChild(doc.createTextNode(label))
        info = bookmark.appendChild(doc.createElement("info"))
        meta = info.appendChild(doc.createElement("metadata"))
        meta.setAttribute("owner", "http://freedesktop.org")
        meta.appendChild(doc.createElement("bookmark:icon")).setAttribute("name", icon)
        kde = info.appendChild(doc.createElement("metadata"))
        kde.setAttribute("owner", "http://www.kde.org")
        kde.appendChild(doc.createElement("ID")).appendChild(doc.createTextNode(str(uuid4())))
        root.insertBefore(bookmark, anchor.nextSibling if anchor else None)
        anchor = bookmark
        changed = True
    if not changed:
        return original
    root.setAttribute("xmlns:bookmark", "http://www.freedesktop.org/standards/desktop-bookmarks")
    return doc.toxml() + "\n"


class Restyle:
    """Change the look of the running desktop. Stops the panels and wallpaper meanwhile."""
    SHELL = "plasma-plasmashell.service"
    # Palette, widget style, icons and cursor, as KGlobalSettings numbers them.
    CHANGES = (0, 2, 4, 5)
    ON_BY_DEFAULT = {"blurEnabled", "squashEnabled"}

    def __enter__(self):
        if self.run("systemctl", "--user", "is-active", "--quiet", self.SHELL):
            raise SystemExit("--now needs a running Plasma session. Leave it out.")
        self.run("systemctl", "--user", "stop", self.SHELL)

    def __exit__(self, *_):
        # Also after an error, so the panels always come back.
        self.run("systemctl", "--user", "daemon-reload")
        self.run("qdbus6", "org.kde.KWin", "/KWin", "reconfigure")
        plugins = read_ini(CONFIG / "kwinrc")
        for key in self.effects():
            on = plugins.getboolean("Plugins", key, fallback=key in self.ON_BY_DEFAULT)
            self.run("qdbus6", "org.kde.KWin", "/Effects", "loadEffect" if on else "unloadEffect",
                     key.removesuffix("Enabled"))
        for change in self.CHANGES:
            self.run("dbus-send", "--session", "--type=signal", "/KGlobalSettings",
                     "org.kde.KGlobalSettings.notifyChange", f"int32:{change}", "int32:0")
        self.run("systemctl", "--user", "start", self.SHELL)

    @staticmethod
    def effects():
        """The effects that any style switches on or off."""
        found = {key for file in REPO.glob("styles/*/kde/.config/kwinrc")
                 for key in parse(file.read_text()).get("[Plugins]", {})}
        # Blur and glass first, so the gap between them is short.
        return sorted(found | {"blurEnabled"}, key=lambda k: (k not in ("blurEnabled", "glassEnabled"), k))

    @staticmethod
    def run(*command):
        try:
            return subprocess.run(command, stdout=subprocess.DEVNULL, timeout=30).returncode
        except (OSError, subprocess.TimeoutExpired) as exc:
            print(f"Skipped: {exc}", file=sys.stderr)
            return 1


def arguments():
    parser = argparse.ArgumentParser(prog="install.sh", description="Install the dotfiles.")
    parser.add_argument("-n", "--dry-run", action="store_true", help="show the plan, change nothing")
    parser.add_argument("--now", action="store_true",
                        help="change the running desktop too; the panels go away for a few seconds")
    parser.add_argument("--style", choices=names("styles"), help="the look to use")
    parser.add_argument("--screens", choices=names("screens"), help="the screen layout to use")
    parser.add_argument("words", nargs="*", metavar="[status|capture] [package...]")
    args = parser.parse_args()
    args.mode = "dry-run" if args.dry_run else "install"
    if args.words and args.words[0] in ("status", "capture"):
        args.mode = args.words.pop(0)
    if args.now and args.mode != "install":
        parser.error("--now only works with an install")
    return args


def install(installer, chosen, saved, style, screens):
    for package in chosen:
        if package == "kde":
            # First, because it reads a location from the old weather widget.
            installer.desktop_extras()
        installer.package(package)
    if installer.mode == "install":
        STATE.parent.mkdir(parents=True, exist_ok=True)
        STATE.write_text(json.dumps(installer.state, indent=1))
        CONFIG.mkdir(parents=True, exist_ok=True)
        lines = [f"style={style}", f"screens={screens}",
                 f"packages={saved.get('packages') or ' '.join(chosen)}"]
        CHOICES.write_text("[Dotfiles]\n" + "\n".join(lines) + "\n")


def main():
    args = arguments()
    choices = read_ini(CHOICES)
    saved = choices["Dotfiles"] if choices.has_section("Dotfiles") else {}
    style, screens = args.style or saved.get("style"), args.screens or saved.get("screens")
    if not style or not screens:
        raise SystemExit("Choose a look and a screen layout the first time, for example:\n"
                         "  ./install.sh -n --style graphite --screens dual\n"
                         f"Styles: {', '.join(names('styles'))}. Screens: {', '.join(names('screens'))}.")
    stack = layers(style, screens)
    known = packages(stack)
    chosen = args.words or saved.get("packages", "").split() or known
    if unknown := set(chosen) - set(known):
        raise SystemExit(f"No such package: {', '.join(sorted(unknown))}. Choose from {', '.join(known)}.")

    replacements = {"HOME_URL": HOME.as_uri()}
    if "kde" in chosen:
        try:
            replacements = values(style, screens)
        except (OSError, KeyError, ValueError) as exc:
            raise SystemExit(f"Check the Plasma activity and displays after first login: {exc}")
    if args.mode == "capture":
        capture(stack, chosen, replacements)
        return

    state = json.loads(STATE.read_text()) if STATE.is_file() else {}
    print(f"Style {style}, screens {screens}")
    installer = Installer(args.mode, stack, replacements, state)
    if args.now:
        with Restyle():
            installer.busy = installer.busy - {PANELS, "plasmashellrc"}
            install(installer, chosen, saved, style, screens)
    else:
        install(installer, chosen, saved, style, screens)
    if installer.held:
        print("\nPlasma is running and would overwrite the files marked 'waiting'.\n"
              "To finish, log out, switch to a text console (Ctrl+Alt+F3), sign in and run ./install.sh")


if __name__ == "__main__":
    main()
