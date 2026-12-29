# Graphite desktop

Check out `rice/graphite` before following the [desktop restore steps](README.md#restore-the-desktop).
This branch contains the Graphite colour scheme, Klassy Garden Ornaments
settings, custom Dolphin and ZapZap icons, St. Moritz wallpaper and Ghostty
palette. It was captured on Plasma 6.8.4 with two adjacent 1920×1080 displays.

## Install the theme dependencies

Install [Klassy](https://aur.archlinux.org/packages/klassy) for the window
decoration. The saved settings used version 6.7.4-2. Install WhiteSur and
Bibata in your account before restoring the KDE package. These commands
are for a fresh account. If the themes already exist, check the versions first.

```bash
(
    set -eu
    icons="$HOME/.local/share/icons"
    mkdir -p "$icons"
    for name in WhiteSur WhiteSur-dark Bibata-Modern-Classic; do
        if [[ -e "$icons/$name" || -L "$icons/$name" ]]; then
            echo "Already installed: $name" >&2
            exit 1
        fi
    done
    temp=$(mktemp -d)
    trap 'rm -rf -- "$temp"' EXIT
    cd "$temp"
    git clone https://github.com/vinceliuice/WhiteSur-icon-theme.git whitesur
    git -C whitesur checkout --detach 73d8040da51a9ed74e47c7366e7e9ff437601a5c
    mkdir stage
    (cd whitesur && bash install.sh -p -d "$temp/stage")
    for name in WhiteSur WhiteSur-dark; do
        cp -a "stage/$name" "$icons/"
        cp whitesur/{AUTHORS,COPYING} "$icons/$name/"
    done
    curl -fLO https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7/Bibata-Modern-Classic.tar.xz
    echo '7d3495864e5bbef02f5e77de760b2905903b63c71495a78ef6306d19a3b556d8  Bibata-Modern-Classic.tar.xz' | sha256sum -c -
    tar -xf Bibata-Modern-Classic.tar.xz -C "$icons"
)
```

The small `WhiteSur-Local-dark` overlay inherits WhiteSur-dark. Both
upstream directories are needed. After installing the dotfiles, log in to
Plasma and check Graphite, WhiteSur Local Dark and Bibata Modern Classic
(24 px) in System Settings. Reapply these settings if GTK apps need a refresh.

## Wallpaper and lock screen

[Renato Muolo's photograph of St. Moritz](https://unsplash.com/photos/evJh_sTH0b8)
is from [Unsplash](https://unsplash.com/license). The two PNGs are the left
and right desktop crops. The lock screen uses the centred panorama on both
screens. The installer keeps the local lock policy in the Daemon section.

## Optional Plasma Login Manager appearance

The hidden `.login` directory is excluded from `install.sh`. Its files are
appearance settings for Plasma Login Manager, separate from the screen
locker. Check `systemctl status display-manager` before using them.

On a new system, choose the panorama in System Settings under Login Screen.
For the exact greeter appearance, back up the existing files first, then
use the following settings with administrator access.

| Source | Destination |
| --- | --- |
| `kde/Pictures/Wallpapers/Panoramas/02-st-moritz.jpg` | `/var/lib/plasmalogin/wallpapers/st-moritz.jpg` |
| `kde/.local/share/color-schemes/Graphite.colors` | `/var/lib/plasmalogin/.local/share/color-schemes/Graphite.colors` |
| `.login/kdeglobals.login` | `/var/lib/plasmalogin/.config/kdeglobals` |
| `.login/plasmalogin.conf` | Merge the Greeter groups into `/etc/plasmalogin.conf` |

Keep the files under the greeter home readable by `plasmalogin` and
the system configuration owned by root. Preserve any other system settings.
The greeter uses Inter and Breeze Dark icons. Check it at the next normal
sign-out. Restarting the display manager terminates active graphical sessions.
