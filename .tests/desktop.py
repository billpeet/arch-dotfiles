"""Check the restored desktop in the disposable HOME created by test-install.sh."""
from configparser import ConfigParser
import json
import os
from pathlib import Path
import shlex
import xml.etree.ElementTree as ET

import dbus

home = Path.home()
config = home / ".config"
data = home / ".local/share"


def settings(filename):
    parser = ConfigParser(interpolation=None, delimiters=("=",), strict=False)
    parser.optionxform = str
    parser.read(config / filename)
    return parser


layout = settings("plasma-org.kde.plasma.desktop-appletsrc")
# Plasma numbers screens by priority. With several screens, the last bar also has the monitor.
if os.environ["SCREENS"] == "single":
    bars = ((28, 0),)
    places = {1: 0, 3: 0}
    images = {1: "02-st-moritz.jpg"}
elif os.environ["SCREENS"] == "dual":
    bars = ((28, 0), (36, 1))
    places = {1: 0, 2: 1, 3: 0, 32: 1}
    images = {1: "Displays/st-moritz-left.png", 2: "Displays/st-moritz-right.png"}
else:
    # 0 is the centre, 1 the portrait on the right, 2 the left.
    bars = ((28, 2), (36, 0))
    places = {1: 0, 2: 1, 69: 2, 32: 0, 76: 1, 3: 2, 70: 1}
    images = {1: "Displays/st-moritz-3-centre.jpg", 2: "Displays/st-moritz-3-portrait.jpg", 69: "Displays/st-moritz-3-left.jpg"}
for panel, screen in bars:
    prefix = f"Containments][{panel}"
    assert layout.getint(prefix, "lastScreen") == screen
    ids = layout[prefix + "][General"]["AppletOrder"].split(";")
    plugins = [layout[f"{prefix}][Applets][{n}"]["plugin"] for n in ids]
    expected = ["org.kde.plasma.kickoff", "org.kde.plasma.appmenu",
                "local.graphite.workspaces", "org.kde.plasma.panelspacer",
                "local.graphite.nowplaying", "org.kde.plasma.panelspacer"]
    if len(bars) > 1 and panel == bars[-1][0]:
        expected.append("local.graphite.monitor")
    expected.extend(["local.graphite.weather", "org.kde.plasma.systemtray", "org.kde.plasma.digitalclock"])
    assert plugins == expected, plugins
    for plugin in plugins:
        if plugin.startswith("local."):
            folder = data / "plasma/plasmoids" / plugin
            assert folder.is_symlink()
            assert json.loads((folder / "metadata.json").read_text())["KPlugin"]["Id"] == plugin
            assert (folder / "contents/ui/main.qml").is_file()

for number, screen in places.items():
    assert layout.getint(f"Containments][{number}", "lastScreen") == screen
for number, name in images.items():
    image = layout[f"Containments][{number}][Wallpaper][org.kde.image][General"]["Image"]
    assert image.endswith("/" + name), image
    assert (home / "Pictures/Wallpapers/Panoramas" / name).is_file()
for prefix in (h for h in layout.sections() if h.endswith("][General") and "AppletOrder" in layout[h]):
    for n in layout[prefix]["AppletOrder"].split(";"):
        assert layout.has_section(prefix.removesuffix("][General") + f"][Applets][{n}"), (prefix, n)

assert not (data / "plasma/plasmoids/local.graphite.weather/contents/ui/Location.qml").exists()
assert settings("graphite-panel.ini")["Weather"]["City"] == '"Example, City"'
assert settings("graphite-panel.ini").getfloat("Weather", "Longitude") == 2.5
assert settings("plasmanotifyrc")["Applications][example"]["ShowPopups"] == "false"
assert settings("plasmanotifyrc").getint("Notifications", "PopupTimeout") == 4000
assert settings("klipperrc").getint("General", "MaxClipItems") == 100
assert settings("klipperrc").getboolean("General", "SaveImages")
assert settings("krunnerrc").getboolean("Plugins", "local-projectsEnabled")
assert settings("dolphinrc")["VersionControl"]["enabledPlugins"] == "Git"
assert settings("dolphinrc")["General"]["LocalOnly"] == "keep"
assert settings("kglobalshortcutsrc")["plasmashell"]["toggle do not disturb"].startswith("Meta+Shift+N,")
for name in ("kdeglobals", "kglobalshortcutsrc", "plasmanotifyrc", "klipperrc", "dolphinrc", "krunnerrc", "graphite-panel.ini"):
    assert not (config / name).is_symlink()
    assert (config / name).stat().st_mode & 0o077 == 0
assert (data / "kio/servicemenus/local-open-vscode.desktop").stat().st_mode & 0o100
places = ET.parse(data / "user-places.xbel")
urls = [entry.get("href") for entry in places.findall("bookmark")]
for path in ("src", "Projects", "Projects/worktrees"):
    assert urls.count((home / path).as_uri()) == 1
assert "remote:/" in urls
assert places.findtext("bookmark/title") == "My source"

# Exercise D-Bus activation and search only. Never launch any desktop application.
service = data / "dbus-1/services/local.graphite.Projects.service"
runner = home / ".local/libexec/krunner-projects.py"
assert shlex.split(service.read_text().split("Exec=")[1]) == ["/usr/bin/python", "-I", str(runner)]
repo = home / "src/Example"
admin = repo / ".git/worktrees/feature"
tree = home / "Projects/worktrees/sample"
admin.mkdir(parents=True, exist_ok=True)
tree.mkdir(parents=True, exist_ok=True)
(admin / "HEAD").write_text("ref: refs/heads/demo\n")
(admin / "gitdir").write_text(str(tree / ".git") + "\n")
(tree / ".git").write_text(f"gitdir: {admin}\n")
api = dbus.Interface(dbus.SessionBus().get_object("local.graphite.Projects", "/runner"), "org.kde.krunner1")
for verb in ("repo", "term", "folder"):
    hits = api.Match(verb + " example")
    assert hits[0][0] == f"{verb}|{repo}" and hits[1][0] == f"{verb}|{tree}"
assert api.Match("repo demo")[0][0] == f"repo|{tree}"
assert not api.Match("unrelated")
