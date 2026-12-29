#!/usr/bin/env bash
# Verify installation against disposable settings, including a second install.
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/test home"
unset PLASMA_ACTIVITY PLASMA_OUTPUTS
cfg="$HOME/.config"
mkdir -p "$cfg"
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
echo "Dry run, backup, rendered settings, repeat install and status passed."
