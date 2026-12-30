#!/usr/bin/env bash
# Install the dotfiles: shared settings, then a style, then a screen layout.
#
#   ./install.sh [-n] [--style NAME] [--screens NAME] [package...]
#   ./install.sh status [package...]    show what differs from the repo
#   ./install.sh capture [package...]   copy changed KDE settings back into the repo
#
# -n shows the plan without changing anything. The style, screens and packages are
# remembered in ~/.config/dotfiles.ini. Files that get replaced are kept in
# ~/.dotfiles-backup/<timestamp>/.
exec python3 -B "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/dotfiles.py" "$@"
