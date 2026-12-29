# dotfiles

Arch + KDE Plasma 6 (Wayland).

This is the **Graphite** branch. Start with [theme dependencies and login
screen settings](GRAPHITE.md), then follow the desktop restore steps below.

## Layout

Each top-level directory is a package whose contents mirror `$HOME`
(GNU Stow layout):

| Package      | What                                                        |
|--------------|-------------------------------------------------------------|
| `bash`       | `.bashrc`, `.bash_profile`                                  |
| `git`        | `.gitconfig`                                                |
| `npm`        | `.npmrc` (global prefix only — no tokens)                   |
| `gh`         | GitHub CLI config (`hosts.yml` with auth is **not** tracked) |
| `ghostty`    | Ghostty, Starship, Bash history search and Git completion              |
| `fontconfig` | `fonts.conf`                                                |
| `xdg`        | `mimeapps.list`, `user-dirs.dirs`                           |
| `kde`        | Plasma/KWin/theme/shortcuts/panel layout + KDE app configs  |
| `polycode`   | PolyCode AppImage launcher + icon (AppImage itself not tracked) |
| `elecwhat`   | ElecWhat launcher override using the official WhatsApp icon (copy of the packaged `.desktop`; re-sync if `elecwhat-bin` changes it) |

## Install

```sh
./install.sh            # link everything
./install.sh kde bash   # link specific packages
./install.sh -n         # dry run
./install.sh status     # check links and rendered layouts
```

Most files are linked individually. The installer backs up differing files
to `~/.dotfiles-backup/<timestamp>/`. Review the dry run first.

Some programs write through symlinks. Review `git diff` for private data
before committing. Others replace a link with a regular file when saving.
`./install.sh status` flags these as `UNLINKED`. The KDE installer renders
files ending in `.in` as local copies. Edit the templates to share changes.

KDE packages (global themes etc.) must be linked as whole directories
(KPackage rejects files that symlink outside the package), so those
directories contain a `.link-whole-dir` marker that `install.sh` honours.

## Restore the desktop

Install the prerequisites on a current Arch Plasma 6 system.

```sh
sudo pacman -S --needed python git ghostty starship inter-font ttf-jetbrains-mono-nerd
sudo pacman -S --needed python-dbus python-gobject ksystemstats libksysguard
sudo pacman -S --needed dolphin dolphin-plugins ffmpegthumbs kdegraphics-thumbnailers
```

1. Sign in once, set up two side-by-side displays with the left display primary,
   open Dolphin once to initialise Places, then log out of Plasma.
   Use a text console to avoid Plasma overwriting the
   panel layout on exit.
2. From the desired branch run `./install.sh -n bash ghostty kde`. Review the
   app preferences, shortcuts and panels that will be replaced. For just the
   terminal, use `./install.sh bash ghostty`.
3. Run `./install.sh bash ghostty kde`, then `./install.sh status bash ghostty kde`.
   Sign back in. Dock launchers for optional applications such as Helium,
   PeetMail, T3 Code, Teams, ZapZap and Signal require those applications.

The two top bars and floating docks include the local `local.dockgap` widget.
The four desktops share a 60/40 split on the left and a full-height pane next
to stacked panes on the right. Meta+W opens Overview, Meta+G shows the grid
and Meta+Shift+F1 through F4 send windows to individual desktops.

`plasma-layout.py` renders `.in` files as private local copies. It reads the
activity and output IDs from the target account and reuses its first four
desktop IDs where possible. Keep edits to these layouts in the templates.
For multiple saved monitor pairs or activities, set `PLASMA_OUTPUTS` to the
comma-separated left and right UUIDs from `~/.config/kwinoutputconfig.json`
and `PLASMA_ACTIVITY` to the UUID from `~/.config/kactivitymanagerdrc`.
Restoring replaces the current panel layout for the account.

## Panels and productivity

Both top bars include a desktop picker, media controls that hide when idle,
and weather. The right bar also includes CPU, memory and GPU graphs. Click
the graphs for temperatures, 60 seconds of activity and network rates.
The installer detects the CPU and default network interface where possible.
Override `Processor` and `Interface` under `[Monitor]` in the private file
`~/.config/graphite-panel.ini`. Use `Interface=all` for aggregate traffic.

Weather is optional. On first install the installer transfers the original
widget's location if present. Otherwise it leaves weather unconfigured.
To enable it, edit the existing `[Weather]` section in that same local file.
This example uses a quoted city label and decimal coordinates for London.

```ini
[Weather]
City="London, UK"
Latitude=51.51
Longitude=-0.13
```

Sign out and back in after changing this file. Both weather widgets send
the coordinates to [Open-Meteo](https://open-meteo.com/) for forecasts.
They display times in the desktop's local time zone. Keep the file private.

- **Meta+Space** opens KRunner. Type `repo name`, `term name` or `folder name`
  for VS Code, Ghostty or Dolphin. Search covers checkouts in `~/src`,
  `~/.dotfiles` and registered worktrees under `~/src`, `~/Projects` or
  `~/.t3/worktrees`. Include a branch fragment to narrow the results.
  VS Code actions require a working `/usr/bin/code`.
- **Meta+V** opens the clipboard. Klipper retains up to 100 items including
  images across logins. Its history can be included in home backups.
- **Meta+Shift+N** toggles Do Not Disturb. Normal banners default to four
  seconds at the top right. Low-priority messages go to history.
- **Dolphin** includes Git integration, PDF and video previews and an
  Open in VS Code action. The installer adds three local shortcuts to
  an existing KDE Places file, preserving custom bookmarks. Create
  `~/src`, `~/Projects` and `~/Projects/worktrees` as needed.
  If Places was skipped, open Dolphin once and repeat the KDE install.

Run `./test-install.sh` to check a clean install and an upgrade in disposable
home directories. The project search test uses a private D-Bus session.

## Themes live on branches

`master` holds everything that isn't the look: layout, panels, shortcuts,
fonts, app configs. Colour schemes, global themes, icons, cursors, wallpaper
and terminal colours live on `rice/<name>` branches (e.g. `rice/catppuccin`)
that sit on top of master. Make config changes on master and merge master
into the rice branch; keep only theming commits on the rice branch.

## Adding a file

```sh
mkdir -p kde/.config
mv ~/.config/somerc kde/.config/
./install.sh kde
```

## Deliberately not tracked

- Secrets: `~/.ssh`, `~/.gnupg`, `gh/hosts.yml`, `opencode/service.json`
- Machine/hardware-specific: `kwinoutputconfig.json` (monitor layout)
- Local state including `graphite-panel.ini`, `kactivitymanagerd-*`, `kconf_updaterc`,
  `baloofilerc`, `session/`, `user-places.xbel`, `kdedefaults/`
- Generated by Plasma from `kdeglobals`: `gtk-3.0/`, `gtk-4.0/`,
  `.gtkrc-2.0`, `xsettingsd/` (re-apply the theme in System Settings to
  regenerate)
