#!/usr/bin/env bash
# Verify each screen layout, style switching and capture in disposable homes.
set -euo pipefail
cd "$(dirname "$0")"
if [[ $# = 0 ]]; then
    "$0" single & single=$!
    "$0" dual & dual=$!
    "$0" triple & triple=$!
    wait "$single" && wait "$dual" && wait "$triple"
    exit
fi
screens=$1
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
trap 'echo "FAILED: $screens, line $LINENO" >&2' ERR
# Work on a copy, because capture edits the repo.
mkdir "$tmp/repo"
cp -a base styles screens install.sh dotfiles.py .tests "$tmp/repo/"
cd "$tmp/repo"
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
uuid() { cat /proc/sys/kernel/random/uuid; }
left=$(uuid) centre=$(uuid) right=$(uuid) activity=$(uuid) desktop=$(uuid) old=$(uuid)
printf '[activities]\n%s=Default\n' "$activity" > "$cfg/kactivitymanagerdrc"
printf '[Desktops]\nId_1=%s\n\n[Tiling][%s][%s]\npadding=4\n\n[Xwayland]\nScale=2\n' "$desktop" "$desktop" "$old" > "$cfg/kwinrc"
printf '[Daemon]\nTimeout=7\n' > "$cfg/kscreenlockerrc"
if [[ $screens = single ]]; then
    ids=("$left"); outputs="$left"
    setup='{"outputIndex":1,"enabled":true,"priority":1,"position":{"x":0}}'
elif [[ $screens = dual ]]; then
    ids=("$left" "$right"); outputs="$left,$right"
    setup='{"outputIndex":0,"enabled":true,"priority":2,"position":{"x":1920}},
           {"outputIndex":1,"enabled":true,"priority":1,"position":{"x":0}}'
else
    ids=("$left" "$centre" "$right"); outputs="$left,$centre,$right"
    setup='{"outputIndex":0,"enabled":true,"priority":2,"position":{"x":4179}},
           {"outputIndex":1,"enabled":true,"priority":3,"position":{"x":0}},
           {"outputIndex":2,"enabled":true,"priority":1,"position":{"x":1920}}'
fi
cat > "$cfg/kwinoutputconfig.json" <<JSON
[{"name":"outputs","data":[{"uuid":"$right"},{"uuid":"$left"},{"uuid":"$centre"}]},
 {"name":"setups","data":[{"outputs":[$setup]}]}]
JSON
cp -a "$HOME" "$tmp/before"

# A first install needs a style and a layout, and a dry run changes nothing.
if ./install.sh kde > /dev/null 2>&1; then false; fi
./install.sh -n --style graphite --screens "$screens" bash ghostty kde > "$tmp/plan"
diff -r "$tmp/before" "$HOME"
./install.sh --style graphite --screens "$screens" bash ghostty kde > "$tmp/installed"
cmp "$tmp/before/.config/kwinrc" "$HOME"/.dotfiles-backup/*/.config/kwinrc
test -L "$cfg/ghostty/config.ghostty"
test -L "$HOME/.local/share/plasma/plasmoids/local.dockgap"
test ! -L "$cfg/kwinrc"
test ! -L "$cfg/kdeglobals"
grep -Fxq "Id_1=$desktop" "$cfg/kwinrc"
grep -Fxq 'Scale=2' "$cfg/kwinrc"
if grep -Fq "$old" "$cfg/kwinrc"; then false; fi
grep -Fxq 'Timeout=7' "$cfg/kscreenlockerrc"
for id in "${ids[@]}"; do
    test "$(grep -Fc "][$id]" "$cfg/kwinrc")" = 4
done
panels="$cfg/plasma-org.kde.plasma.desktop-appletsrc"
test "$(grep -Fc "activityId=$activity" "$panels")" = "${#ids[@]}"
test "$(grep -Fc 'plugin=local.dockgap' "$panels")" = "${#ids[@]}"
grep -Fq 'test%20home/Pictures/' "$panels"
grep -Fq 'test%20home/Pictures/' "$cfg/kscreenlockerrc"
if grep -rlE '@[A-Z][A-Z0-9_]*@' "$cfg" --include='*rc' --include=kdeglobals; then false; fi

# A second install uses the saved choices and has nothing to do.
quiet() { if grep -E '^(backup|write|link|unlink|waiting|missing|differs|UNLINKED) ' "$1"; then false; fi; }
./install.sh > "$tmp/repeat"
quiet "$tmp/repeat"
grep -Fxq '[bash]' "$tmp/repeat"
if grep -Fxq '[git]' "$tmp/repeat"; then false; fi
./install.sh status > "$tmp/status"
quiet "$tmp/status"
cmp "$tmp/before/.local/share/user-places.xbel" "$HOME"/.dotfiles-backup/*/.local/share/user-places.xbel
SCREENS=$screens dbus-run-session -- /usr/bin/python -I .tests/desktop.py

# Widget state that Plasma adds is kept.
printf '\n[Containments][3][Applets][6][Configuration]\npopupHeight=400\n' >> "$panels"
./install.sh > "$tmp/repeat"
quiet "$tmp/repeat"
grep -Fxq 'popupHeight=400' "$panels"

# Switching style changes the look only, and switching back restores it exactly.
state() { (cd "$HOME" && find . -path ./.dotfiles-backup -prune -o -path ./.local/state -prune -o \( -type f -exec sha256sum {} + \) -o -type l -printf '%p %l\n' | sort); }
state > "$tmp/graphite"
cp "$cfg/kglobalshortcutsrc" "$cfg/klipperrc" "$cfg/plasmashellrc" "$tmp/"
printf '[Extra]\nMine=1\n' >> "$cfg/klassy/klassyrc"
./install.sh --style breeze-dark > "$tmp/switch"
for f in kglobalshortcutsrc klipperrc plasmashellrc; do cmp "$tmp/$f" "$cfg/$f"; done
grep -Fxq 'ColorScheme=BreezeDark' "$cfg/kdeglobals"
grep -Fxq 'BrowserApplication=helium.desktop' "$cfg/kdeglobals"
if grep -Eq 'WhiteSur|LookAndFeel' "$cfg/kdeglobals"; then false; fi
if grep -Fq 'klassy' "$cfg/kwinrc"; then false; fi
if grep -Fq 'st-moritz' "$panels" "$cfg/kscreenlockerrc"; then false; fi
grep -Fxq 'Timeout=7' "$cfg/kscreenlockerrc"
test "$(tr -d '\n' < "$cfg/klassy/klassyrc")" = '[Extra]Mine=1'
test ! -e "$HOME/.local/share/color-schemes/Graphite.colors"
test -f styles/graphite/kde/.local/share/color-schemes/Graphite.colors
grep -Fxq "accent = 'blue'" "$cfg/ghostty/starship.toml"
./install.sh status > "$tmp/status"
quiet "$tmp/status"
./install.sh --style graphite > "$tmp/switch"
./install.sh status > "$tmp/status"
quiet "$tmp/status"
state > "$tmp/again"
# Files that lost and regained keys can have them in another order.
diff <(grep -vE 'kwinrc|kdeglobals|kscreenlockerrc|klassyrc|appletsrc|dotfiles.ini' "$tmp/graphite") \
     <(grep -vE 'kwinrc|kdeglobals|kscreenlockerrc|klassyrc|appletsrc|dotfiles.ini' "$tmp/again")

# Liquid glass also changes the panels, only for its own style, and leaves nothing behind.
./install.sh --style liquid-glass > "$tmp/switch"
./install.sh status > "$tmp/status"
quiet "$tmp/status"
grep -Fxq 'glassEnabled=true' "$cfg/kwinrc"
bars=$(grep -c '^floatingApplets=1' "$cfg/plasmashellrc")
test "$bars" = "${#ids[@]}"
test -L "$HOME/.local/share/systemd/user/plasma-workspace.target.wants/glass-check.service"
./install.sh --style graphite > "$tmp/switch"
./install.sh status > "$tmp/status"
quiet "$tmp/status"
if grep -rqiE 'glass|floatingApplets|MacTahoe' "$cfg" --include='*rc' --include=kdeglobals; then false; fi
test ! -e "$HOME/.local/bin/glass-check"

# Changes made in System Settings are named, and captured into the right layer.
sed -i 's/^MaxClipItems=.*/MaxClipItems=55/' "$cfg/klipperrc"
sed -i 's/^BlurStrength=.*/BlurStrength=3/' "$cfg/kwinrc"
sed -i '0,/^launchers=.*/s//launchers=applications:example.desktop/' "$panels"
./install.sh status kde > "$tmp/status"
grep -Fq 'MaxClipItems: 55 here, 100 in base/kde/.config/klipperrc' "$tmp/status"
grep -Fq 'BlurStrength: 3 here, 9 in styles/graphite/kde/.config/kwinrc' "$tmp/status"
./install.sh capture > "$tmp/captured"
test "$(wc -l < "$tmp/captured")" = 3
grep -Fxq 'MaxClipItems=55' base/kde/.config/klipperrc
grep -Fxq 'BlurStrength=3' styles/graphite/kde/.config/kwinrc
grep -Fxq 'launchers=applications:example.desktop' "screens/$screens/kde/.config/${panels##*/}"
grep -Fxq 'Id_1=@DESKTOP_1@' base/kde/.config/kwinrc
./install.sh status > "$tmp/status"
quiet "$tmp/status"

# Files that a running Plasma would overwrite are left for later.
python3 -c 'import socket,sys; socket.socket(socket.AF_UNIX).bind(sys.argv[1])' "$XDG_RUNTIME_DIR/wayland-0"
cp "$panels" "$tmp/panels"
./install.sh --style breeze-dark > "$tmp/switch"
grep -Eq '^waiting .*appletsrc' "$tmp/switch"
cmp "$tmp/panels" "$panels"
rm "$XDG_RUNTIME_DIR/wayland-0"
./install.sh > "$tmp/switch"
if grep -Fq 'st-moritz' "$panels"; then false; fi

# A clean account has no location and makes no forecast request by default.
export HOME="$tmp/fresh"
export XDG_DATA_HOME="$HOME/.local/share" XDG_CONFIG_HOME="$HOME/.config" XDG_CACHE_HOME="$HOME/.cache"
mkdir -p "$XDG_DATA_HOME"
printf '<xbel/>' > "$XDG_DATA_HOME/user-places.xbel"
PLASMA_ACTIVITY="$activity" PLASMA_OUTPUTS="$outputs" ./install.sh --style graphite --screens "$screens" kde > "$tmp/fresh-log"
grep -Fxq '[Weather]' "$XDG_CONFIG_HOME/graphite-panel.ini"
if grep -Eq '^(City|Latitude|Longitude)=' "$XDG_CONFIG_HOME/graphite-panel.ini"; then false; fi
echo "$screens: install, dry run, backup, panels, KRunner, repeat, status, style switch, capture and fresh account passed."
