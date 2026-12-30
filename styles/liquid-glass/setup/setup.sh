#!/usr/bin/env bash
# Install what the liquid glass style needs: the KWin effect, icons, cursor and wallpaper.
#   ./setup.sh          everything
#   ./setup.sh effect   only rebuild the effect, after a KWin update
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
share="${XDG_DATA_HOME:-$HOME/.local/share}"
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT

fetch() { # repository commit
    git init -q "$temp/$1"
    git -C "$temp/$1" fetch -q --depth 1 "https://github.com/vinceliuice/$1.git" "$2"
    git -C "$temp/$1" checkout -q FETCH_HEAD
}

put() { # source destination
    if [[ -e $2 || -L $2 ]]; then
        echo "Already installed: $2"
        return
    fi
    mkdir -p "$(dirname "$2")"
    cp -a "$1" "$2"
    echo "Installed: $2"
}

effect() {
    cp "$here/PKGBUILD" "$here/clear-bars.patch" "$temp/"
    # --force, because a rebuild for a new KWin keeps the same package version.
    (cd "$temp" && MAKEFLAGS="-j$(nproc)" makepkg --force --syncdeps --install)
}

looks() {
    fetch MacTahoe-icon-theme 839848b9a8a38a92a6936e30c4abe35cc6f2546d
    fetch MacTahoe-kde cbf6a1f71b591d143184855d62f6272ce533e7c3
    mkdir "$temp/icons"
    bash "$temp/MacTahoe-icon-theme/install.sh" -d "$temp/icons" > /dev/null
    for name in MacTahoe MacTahoe-dark; do
        cp "$temp"/MacTahoe-icon-theme/{AUTHORS,COPYING} "$temp/icons/$name/"
        put "$temp/icons/$name" "$share/icons/$name"
    done
    put "$temp/MacTahoe-icon-theme/cursors/dist-dark" "$share/icons/MacTahoe-dark-cursors"
    put "$temp/MacTahoe-kde/wallpapers/MacTahoe-Dark" "$share/wallpapers/MacTahoe-Dark"
}

case ${1:-all} in
    all) looks; effect ;;
    effect) effect ;;
    looks) looks ;;
    *) sed -n '2,4s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
