#!/usr/bin/env bash
# Verify installation against disposable settings, including a second install.
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/test home"
unset PLASMA_ACTIVITY PLASMA_OUTPUTS
cfg="$HOME/.config"
export XDG_DATA_HOME="$HOME/.local/share" XDG_CONFIG_HOME="$cfg" XDG_CACHE_HOME="$HOME/.cache"
export XDG_RUNTIME_DIR="$tmp/runtime"
mkdir -m 700 "$XDG_RUNTIME_DIR"
legacy="$XDG_DATA_HOME/plasma/plasmoids/local.graphite.weather/contents/ui"
mkdir -p "$cfg" "$legacy"
cat > "$legacy/Location.qml" <<'QML'
import QtQml
QtObject {
    readonly property string city: "Example, City"
    readonly property real latitude: 1.25
    readonly property real longitude: 2.5
}
QML
printf '[General]\nLocalOnly=keep\n' > "$cfg/dolphinrc"
printf '[Notifications]\nPopupTimeout=6000\n\n[Applications][example]\nShowPopups=false\n' > "$cfg/plasmanotifyrc"
python3 - <<'PYTEST'
from pathlib import Path
home = Path.home()
(home / ".local/share/user-places.xbel").write_text(
    f'<xbel><bookmark href="{(home / "src").as_uri()}"><title>My source</title></bookmark>'
    '<bookmark href="remote:/"><title>Network</title></bookmark></xbel>')
PYTEST
left=$(cat /proc/sys/kernel/random/uuid)
right=$(cat /proc/sys/kernel/random/uuid)
activity=$(cat /proc/sys/kernel/random/uuid)
desktop=$(cat /proc/sys/kernel/random/uuid)
printf '[activities]\n%s=Default\n' "$activity" > "$cfg/kactivitymanagerdrc"
printf '[Desktops]\nId_1=%s\n\n[Xwayland]\nScale=2\n' "$desktop" > "$cfg/kwinrc"
printf '[Daemon]\nTimeout=7\n' > "$cfg/kscreenlockerrc"
cat > "$cfg/kwinoutputconfig.json" <<JSON
[{"name":"outputs","data":[{"uuid":"$right"},{"uuid":"$left"}]},
 {"name":"setups","data":[{"outputs":[
  {"outputIndex":0,"enabled":true,"priority":2,"position":{"x":1920}},
  {"outputIndex":1,"enabled":true,"priority":1,"position":{"x":0}}
 ]}]}]
JSON
cp -a "$HOME" "$tmp/before"
./install.sh -n bash ghostty kde > "$tmp/plan"
diff -r "$tmp/before" "$HOME"
./install.sh bash ghostty kde > "$tmp/installed"
cmp "$tmp/before/.config/kwinrc" "$HOME"/.dotfiles-backup/*/.config/kwinrc
test -L "$cfg/ghostty/starship.toml"
test -L "$HOME/.local/share/plasma/plasmoids/local.dockgap"
test ! -L "$cfg/kwinrc"
grep -Fxq "Id_1=$desktop" "$cfg/kwinrc"
grep -Fxq 'Scale=2' "$cfg/kwinrc"
grep -Fxq 'Timeout=7' "$cfg/kscreenlockerrc"
for id in "$left" "$right"; do
    test "$(grep -Fc "][$id]" "$cfg/kwinrc")" = 4
done
panels="$cfg/plasma-org.kde.plasma.desktop-appletsrc"
test "$(grep -Fc "activityId=$activity" "$panels")" = 2
test "$(grep -Fc 'plugin=local.dockgap' "$panels")" = 2
if [[ -f kde/.config/kscreenlockerrc.in ]]; then
    grep -Fq 'test%20home/Pictures/' "$panels"
    grep -Fq 'test%20home/Pictures/' "$cfg/kscreenlockerrc"
    test -r "$HOME/Pictures/Wallpapers/Panoramas/Displays/st-moritz-left.png"
    test -r "$HOME/Pictures/Wallpapers/Panoramas/Displays/st-moritz-right.png"
fi
./install.sh bash ghostty kde > "$tmp/repeat"
if grep -E '^(backup|render|link|adopt) ' "$tmp/repeat"; then exit 1; fi
./install.sh status bash ghostty kde > "$tmp/status"
if grep -E '^(missing|differs|OTHER|UNLINKED)' "$tmp/status"; then exit 1; fi
cmp "$tmp/before/.local/share/user-places.xbel" "$HOME"/.dotfiles-backup/*/.local/share/user-places.xbel
dbus-run-session -- /usr/bin/python -I .tests/desktop.py

# A clean account has no location and makes no forecast request by default.
export HOME="$tmp/fresh"
export XDG_DATA_HOME="$HOME/.local/share" XDG_CONFIG_HOME="$HOME/.config" XDG_CACHE_HOME="$HOME/.cache"
mkdir -p "$XDG_DATA_HOME"
printf '<xbel/>' > "$XDG_DATA_HOME/user-places.xbel"
PLASMA_ACTIVITY="$activity" PLASMA_OUTPUTS="$left,$right" ./install.sh kde > "$tmp/fresh-log"
grep -Fxq '[Weather]' "$XDG_CONFIG_HOME/graphite-panel.ini"
if grep -Eq '^(City|Latitude|Longitude)=' "$XDG_CONFIG_HOME/graphite-panel.ini"; then exit 1; fi
echo "Fresh install, migration, dry run, backup, panels, preferences, KRunner, repeat install and status passed."
