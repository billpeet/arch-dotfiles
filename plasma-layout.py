"""Render the two-monitor Plasma layout for this account, without tracking its IDs."""
from configparser import ConfigParser
import json
import os
from pathlib import Path
import re
import shutil
import sys
from tempfile import NamedTemporaryFile
from uuid import UUID, uuid4

HOME = Path.home()
CONFIG = HOME / ".config"
SOURCE = Path(__file__).resolve().parent / "kde/.config"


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


def render(template, dest, replacements):
    text = re.sub(r"@([A-Z0-9_]+)@", lambda m: replacements[m[1]], template.read_text())
    # Keep unrelated KWin settings and local lock policy out of the repository.
    if dest.exists() and dest.name in ("kwinrc", "kscreenlockerrc"):
        headers = set(re.findall(r"^\[.*\]$", text, re.M))
        for block in re.split(r"(?=^\[)", dest.read_text(), flags=re.M):
            if not block.startswith("[") or block.startswith("[Tiling]"):
                continue
            if block.splitlines()[0] not in headers:
                text += "\n" + block.rstrip() + "\n"
    return text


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
        rel = dest.relative_to(HOME)
        text = render(template, dest, replacements)
        if not dest.is_symlink() and dest.is_file() and dest.read_text() == text:
            print("current ", rel)
            continue
        if mode == "status":
            print("differs " if dest.exists() else "missing ", rel)
            continue
        print("would render" if mode == "dry-run" else "render", rel)
        if mode == "dry-run":
            continue
        if dest.exists() or dest.is_symlink():
            saved = Path(backup) / rel
            saved.parent.mkdir(parents=True, exist_ok=True)
            print(f"backup   {rel} -> {saved}")
            shutil.copy2(dest, saved, follow_symlinks=False)
        CONFIG.mkdir(parents=True, exist_ok=True)
        with NamedTemporaryFile(mode="w", dir=CONFIG, delete=False) as tmp:
            tmp.write(text)
        os.replace(tmp.name, dest)


if __name__ == "__main__":
    main(*sys.argv[1:])
