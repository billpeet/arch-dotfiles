# dotfiles

Arch + KDE Plasma 6 (Wayland).

## Layout

Settings are in three layers. A later layer wins over an earlier one, key by key.

| Layer | What goes in it | Choices |
|---|---|---|
| `base/` | Anything that should stay when the look changes: shortcuts, default apps, fonts, notifications, clipboard, virtual desktops, shell, panel widgets | always used |
| `styles/<name>/` | The look: colours, icons, cursor, window decoration, blur and animations, wallpaper, terminal palette | `graphite`, `liquid-glass`, `breeze-dark` |
| `screens/<name>/` | What depends on the monitors: panels, docks and their launchers, tiling | `single`, `dual`, `triple` |

Each layer holds packages whose contents mirror `$HOME`:

| Package | What |
|---|---|
| `bash` | `.bashrc`, `.bash_profile` |
| `git` | `.gitconfig` |
| `npm` | `.npmrc` (global prefix only, no tokens) |
| `gh` | GitHub CLI config (`hosts.yml` with auth is **not** tracked) |
| `ghostty` | Ghostty, Starship, Bash history search and Git completion |
| `fontconfig` | `fonts.conf` |
| `xdg` | `mimeapps.list`, `user-dirs.dirs` |
| `kde` | Plasma, KWin, shortcuts, panels and KDE app settings |
| `hypr` | Hyprland session: Hyprland, lock screen, idle, wallpaper, Rofi and Quickshell |
| `peetmail` | PeetMail as the default mail app, and its window rule |
| `polycode` | PolyCode AppImage launcher and icon (AppImage itself not tracked) |
| `elecwhat` | ElecWhat launcher override using the official WhatsApp icon (copy of the packaged `.desktop`; re-sync if `elecwhat-bin` changes it) |

## Install

```sh
./install.sh -n --style graphite --screens dual bash ghostty kde   # first time: show the plan
./install.sh --style graphite --screens dual bash ghostty kde      # first time: do it
./install.sh                      # again, with the saved choices
./install.sh --style breeze-dark  # change the look only
./install.sh --style graphite --now    # and show it straight away
./install.sh status               # what differs from the repo, and which file sets it
./install.sh capture              # copy changed KDE settings back into the repo
./test-install.sh                 # test everything in disposable home folders
```

The style, screens and packages are saved in `~/.config/dotfiles.ini`, which stays
on the machine. Leave out the packages the first time to install all of them,
including `git` and its identity. Replaced files go to `~/.dotfiles-backup/<timestamp>/`.

Plasma overwrites the panels and shortcuts when it exits. If they need changing while
it is running, the installer leaves them and says `waiting`. Log out, sign in on a text
console and run `./install.sh` again to finish. A new style's colours, icons and
decoration also need a fresh login.

`--now` avoids that for a style. It stops the panels and wallpaper for a few seconds,
installs everything except changed shortcuts, and tells KWin and open apps to reload.
Some apps only change when they are reopened.

How files are installed:

- **KDE settings** (`.config` in `kde` and `peetmail`) are merged into ordinary local
  files. Settings that aren't in the repo are left alone, and private state that
  Plasma writes never reaches the repo. Changing style removes the keys the old style
  set, unless you have changed them since.
- **`.toml` files** are joined in layer order.
- **Everything else** is a symlink. Some programs write through symlinks, so review
  `git diff` for private data before committing.
- **Folders with a `.link-whole-dir` file** are linked whole, because KPackage rejects
  files that link outside the package.

## Changing things

Change a setting in System Settings, then run `./install.sh capture`. It updates keys
that are already tracked, in whichever layer sets them. To track a new key, add it to
the right layer by hand. The test is: **would I still want this with a different look?**
If yes it goes in `base/`, or in `screens/` if it depends on the monitors.

One file can be in several layers. `kdeglobals` has the default browser and fonts in
`base/` and the colours in `styles/`. A style can also override anything in `base/`,
such as the fonts.

To make a new style, copy an existing one:

1. `cp -r styles/breeze-dark styles/<name>`.
2. Edit its settings. `starship.toml` must define every colour name in `[palettes.style]`.
3. List a wallpaper for each screen layout in `style.ini`, or leave it out to use Plasma's.
4. `./install.sh --style <name> --now`.

A style can adjust the panels of one screen layout from `screens/<layout>/` inside its own
folder, which wins over everything else. Files in its `setup/` folder are not installed.

`single` is for a laptop using only its own screen. It has one bar and one dock, and leaves
out the CPU, memory and GPU graphs to save room.

To make a new screen layout, copy one of `screens/` and list its screens from left to
right in `screens.ini`, with their priorities from Display Configuration. Settings can
use `@LEFT@`-style names for the displays, `@WALLPAPER_LEFT@` for the style's wallpaper,
and `@ACTIVITY@`, `@DESKTOP_1@` to `@DESKTOP_4@` and `@HOME_URL@`.

## Restore the desktop

Install the prerequisites on a current Arch Plasma 6 system.

```sh
sudo pacman -S --needed python git ghostty starship inter-font ttf-jetbrains-mono-nerd
sudo pacman -S --needed python-dbus python-gobject ksystemstats libksysguard
sudo pacman -S --needed dolphin dolphin-plugins ffmpegthumbs kdegraphics-thumbnailers
```

1. Install what the style needs. For Graphite, see [its notes](styles/graphite/README.md),
   and for liquid glass [its own](styles/liquid-glass/README.md).
2. Sign in once and set the display priorities to match `screens/<name>/screens.ini`.
   Open Dolphin once to initialise Places, then log out and use a text console.
3. Run the first-time install above with `-n` and review the plan, then run it for real.
4. Sign back in. Dock launchers for optional applications such as Helium, PeetMail,
   T3 Code, Teams, ZapZap and Signal require those applications.

If KWin remembers several matching monitor setups or there are several activities, set
`PLASMA_OUTPUTS` to the comma-separated display UUIDs from left to right, from
`~/.config/kwinoutputconfig.json`, and `PLASMA_ACTIVITY` to the UUID from
`~/.config/kactivitymanagerdrc`. If the current panels don't match the layout, they are
replaced.

## Panels and productivity

The main top bars include a desktop picker, media controls that hide when idle,
and weather. With several screens, one also has CPU, memory and GPU graphs. Click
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

Meta+W opens Overview, Meta+G shows the grid and Meta+Shift+F1 through F4 send windows
to individual desktops. The widgets keep their original `local.graphite` names but
belong to `base/` and follow the colour scheme's focus colour.

## Hyprland

A second session beside Plasma, chosen on the login screen. Pick "Hyprland", not the
"uwsm-managed" one. Log out to change over, because the two share background services.

```sh
sudo pacman -S --needed hyprland hyprlock hypridle hyprpaper hyprshutdown quickshell rofi libqalculate \
    xdg-desktop-portal-hyprland cliphist wl-clipboard grim slurp brightnessctl playerctl wtype
./install.sh hypr
```

Then add `hypr` to `packages` in `~/.config/dotfiles.ini`.

- **Super+/** lists the shortcuts. They follow the KDE ones where there is an equivalent.
- The bar follows the Plasma panel: menu (right-click for power), desktops, now playing, weather,
  system monitor, tray, quick settings and clock. The clock opens the calendar and missed notifications, which last
  until you log out; right-click it for do not disturb. Weather and the system monitor use the same
  `graphite-panel.ini`; the GPU graph only appears with an NVIDIA card. Click a
  section of its panel for the five processes using the most. After editing
  `~/.config/quickshell`, run `qs ipc call shell reload`, and `hyprctl reload` after editing `~/.config/hypr`.
- The dock slides up when the pointer touches the bottom edge. It shows pinned apps, then others that
  are open. Click to open or switch, again for the next
  window, middle-click to open another. Drag a pinned app to move it; right-click to pin or unpin.
  The list is `~/.config/quickshell/dock.json`, which is linked here, so changes show in `git diff`.
  Pinned apps that are not installed are left out.
- `screens.lua` lists the screens from left to right, and `screens/dual/hypr` and `screens/triple/hypr` replace it
  and the wallpaper for two and three screens. `main` in it says where the session starts. Each screen gets its own four desktops (1-4, 11-14), and they switch together as in
  Plasma. To switch them separately, remove the `workspace.active` line in `desktops.lua`. For other monitors, change the
  descriptions to match `hyprctl monitors`.
- **Super+Space** finds apps, open windows, projects, files, settings and actions in one box. Tab narrows it to one
  of those, or to commands.
  It needs `rofi-blocks-git` from the AUR, which has to be rebuilt if a Rofi update stops it loading.
  - Projects are the checkouts KRunner finds, most recently used first. Enter opens VS Code, Alt+Enter Ghostty and Alt+E
    Dolphin. Worktrees are under the Projects tab, or type the project and some of the branch.
  - Files are in the home folder, and on the NAS if `nas-index` lists it on that machine. Start with `nas` to search
    only there. Alt+Enter and Alt+E work here too. Words inside files come from Baloo, which Hyprland starts as Plasma does.
  - Calculations are worked out as they are typed, and Enter copies the answer: `15% of 230`, `5 ft to cm`,
    `50 usd to aud`, `today + 6 weeks`. Start with `=` if it takes one for a search. Angles are in radians unless they
    say `deg`. This needs `libqalculate`, which Plasma installs, and fetches exchange rates at most twice a day.
  - Settings are the System Settings pages that work outside Plasma. For displays, the mouse, wallpaper and so on it opens
    the Hyprland file instead. Actions include `volume 30`, the sound output, screenshots and media. Power ones need their
    whole name, such as `restart`.
  - `:` finds emoji and symbols, as in `:heart` or `:degree`. The emoji words come from `plasma-desktop`.
  - `g`, `yt`, `gh`, `wiki`, `maps`, `reddit`, `npm`, `mdn`, `aw` or `aur` and a space searches that site. Add others to
    `SITES` in `rofi/launcher`. Google is also offered below what it finds.
  - `rofi/launcher` does the searching, and `rofi/theme.rasi` sets the look of this and the clipboard, power and
    shortcut lists. To start again with what it has learned, delete `~/.local/state/rofi-launcher.json`.
- Colours are in `style.lua`, `hyprlock.conf`, `rofi/theme.rasi` and Quickshell's `Theme.qml`. Liquid glass
  has its own copies in `styles/liquid-glass/hypr`. Hyprland blurs what is behind them, but can't bend it as KWin's glass does.
- Notifications come from Quickshell. Don't install Mako, Dunst or SwayNC: they register
  as D-Bus services and can take notifications from Plasma.
- Nothing is enabled in systemd, so none of it starts in Plasma. `hyprland-autostart.target` opens the login apps.
- Hold Ctrl+Alt+Space to dictate with Handy, or tap it to start and stop. Handy needs `wtype` to paste here,
  and `handy` on the `PATH`.
- To try changes in a window inside Plasma:
  `HYPRLAND_NO_SD_TARGET=1 HYPRLAND_NO_SD_VARS=1 Hyprland`.
- After a Qt update, Quickshell may warn that it needs rebuilding until Arch catches up.

## Deliberately not tracked

- Secrets: `~/.ssh`, `~/.gnupg`, `gh/hosts.yml`, `opencode/service.json`
- Machine/hardware-specific: `kwinoutputconfig.json` (monitor layout)
- Local state including `dotfiles.ini`, `graphite-panel.ini`, `kactivitymanagerd-*`, `kconf_updaterc`,
  `baloofilerc`, `session/`, `user-places.xbel`, `kdedefaults/`
- Generated by Plasma from `kdeglobals`: `gtk-3.0/`, `gtk-4.0/`,
  `.gtkrc-2.0`, `xsettingsd/` (re-apply the theme in System Settings to
  regenerate)
