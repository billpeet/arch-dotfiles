"""Render the two-monitor Plasma layout for this account, without tracking its IDs."""
from configparser import ConfigParser
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import sys
from tempfile import NamedTemporaryFile
from uuid import UUID, uuid4
from xml.dom import minidom

HOME = Path.home()
CONFIG = HOME / ".config"
SOURCE = Path(__file__).resolve().parent / "kde/.config"
DATA = HOME / ".local/share"


def screens():
    # KWin stores every previous setup. Use the one with a left primary.
    data = {item["name"]: item["data"] for item in
            json.loads((CONFIG / "kwinoutputconfig.json").read_text())}
    pairs = set()
    for setup in data["setups"]:
        active = [o for o in setup["outputs"] if o["enabled"]]
        if len(active) != 2:
            continue
        left, right = sorted(active, key=lambda o: o["position"]["x"])
        if left["priority"] != 1 or left["position"]["x"] >= right["position"]["x"]:
            continue
        pairs.add(tuple(data["outputs"][o["outputIndex"]]["uuid"] for o in (left, right)))
    if len(pairs) != 1:
        raise ValueError("Set up two displays with the primary on the left or set PLASMA_OUTPUTS=left-uuid,right-uuid")
    return pairs.pop()


def values():
    activity = os.getenv("PLASMA_ACTIVITY")
    if not activity:
        activities = ConfigParser(interpolation=None, delimiters=("=",))
        activities.read(CONFIG / "kactivitymanagerdrc")
        if len(activities["activities"]) != 1:
            raise ValueError("Set PLASMA_ACTIVITY to the desired activity UUID")
        activity = next(iter(activities["activities"]))
    outputs = os.getenv("PLASMA_OUTPUTS")
    left, right = map(UUID, outputs.split(",") if outputs else screens())
    if left == right:
        raise ValueError("Choose two distinct display UUIDs")
    result = {"ACTIVITY": str(UUID(activity)), "LEFT": str(left),
              "RIGHT": str(right), "HOME_URL": HOME.as_uri()}
    kwin = ConfigParser(interpolation=None, delimiters=("=",), strict=False)
    kwin.read(CONFIG / "kwinrc")
    for n in range(1, 5):
        uid = kwin.get("Desktops", f"Id_{n}", fallback=None)
        result[f"DESKTOP_{n}"] = str(UUID(uid) if uid else uuid4())
    return result


def merge_preferences(text, existing):
    """Update managed keys without copying application state into the checkout."""
    if existing and not existing.endswith("\n"):
        existing += "\n"
    groups = re.split(r"(?=^\[)", existing, flags=re.M)
    for block in text.strip().split("\n\n"):
        header, *keys = block.splitlines()
        for index, group in enumerate(groups):
            if group.split("\n", 1)[0] != header:
                continue
            for line in keys:
                prefix = "^" + re.escape(line.split("=", 1)[0]) + "=.*$"
                if re.search(prefix, group, re.M):
                    group = re.sub(prefix, lambda _: line, group, flags=re.M)
                else:
                    group = group.rstrip("\n") + "\n" + line + "\n"
            groups[index] = group
            break
        else:
            groups.append(block + "\n")
    return "".join(groups)


def render(template, dest, replacements):
    text = re.sub(r"@([A-Z0-9_]+)@", lambda m: replacements[m[1]], template.read_text())
    if dest.is_file() and dest.name in {"dolphinrc", "plasmanotifyrc", "krunnerrc", "klipperrc"}:
        return merge_preferences(text, dest.read_text())
    # Keep unrelated KWin settings and local lock policy out of the repository.
    if dest.exists() and dest.name in ("kwinrc", "kscreenlockerrc"):
        headers = set(re.findall(r"^\[.*\]$", text, re.M))
        for block in re.split(r"(?=^\[)", dest.read_text(), flags=re.M):
            if not block.startswith("[") or block.startswith("[Tiling]"):
                continue
            if block.splitlines()[0] not in headers:
                text += "\n" + block.rstrip() + "\n"
    return text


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


def write_local(mode, backup, dest, text):
    rel = dest.relative_to(HOME)
    if not dest.is_symlink() and dest.is_file() and dest.read_text() == text:
        print("current ", rel)
        return
    if mode == "status":
        print("differs " if dest.exists() else "missing ", rel)
        return
    print("would render" if mode == "dry-run" else "render", rel)
    if mode == "dry-run":
        return
    if dest.exists() or dest.is_symlink():
        saved = Path(backup) / rel
        saved.parent.mkdir(parents=True, exist_ok=True)
        print(f"backup   {rel} -> {saved}")
        shutil.copy2(dest, saved, follow_symlinks=False)
    dest.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(mode="w", dir=dest.parent, delete=False) as tmp:
        tmp.write(text)
    os.replace(tmp.name, dest)


def main(mode, backup):
    try:
        replacements = values()
    except (OSError, KeyError, ValueError) as exc:
        message = f"Check the Plasma activity and output configuration after first login: {exc}"
        if mode == "link":
            raise SystemExit(message)
        print(f"Layout unavailable. {message}", file=sys.stderr)
        return
    for template in sorted(SOURCE.glob("*.in")):
        dest = CONFIG / template.stem
        write_local(mode, backup, dest, render(template, dest, replacements))

    service = DATA / "dbus-1/services/local.graphite.Projects.service"
    runner = shlex.quote(str(HOME / ".local/libexec/krunner-projects.py"))
    write_local(mode, backup, service, "[D-BUS Service]\nName=local.graphite.Projects\n"
                f"Exec=/usr/bin/python -I {runner}\n")

    panel = CONFIG / "graphite-panel.ini"
    if not panel.exists():
        write_local(mode, backup, panel, panel_defaults())
    places = DATA / "user-places.xbel"
    if places.is_file() and not places.is_symlink():
        write_local(mode, backup, places, project_places(places.read_text()))
    else:
        print("Skipping Places until KDE creates a local user-places.xbel", file=sys.stderr)


if __name__ == "__main__":
    main(*sys.argv[1:])
