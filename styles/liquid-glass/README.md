# Liquid glass

A dark macOS Tahoe look. The dock, popups, menus and notifications are clear glass that
bends what is behind it, and its edge brightens near the pointer. The top bars
have no glass, like the macOS menu bar. Ghostty is frosted. Other windows stay solid.

Made on Plasma and KWin 6.8.4 with Klassy 6.7.4.

## Install

```sh
styles/liquid-glass/setup/setup.sh          # effect, icons, cursor and wallpaper; asks for sudo
./install.sh --style liquid-glass --now
./install.sh --style graphite --now         # go back
```

Klassy is needed too. See [Graphite's notes](../graphite/README.md).

## After a KWin update

A KWin effect only loads in the KWin version it was built for. At login, `glass-check`
notices when it can't load, turns on standard blur and shows a notification. To rebuild it,
then log in again:

```sh
styles/liquid-glass/setup/setup.sh effect
```

## Adjust it

The settings are in `kde/.config/kwinrc` under `[Effect-blurplus]`, or in System Settings
under Desktop Effects, Glass.

| Change | Key |
|---|---|
| Frost in popups and Ghostty | `BlurStrength` |
| Frost in the dock | `DockBlurStrength` |
| How much the edges bend | `RefractionStrength`, `RefractionEdgeSize` |
| Rainbow fringe | `RefractionRGBFringing` |
| Light at the pointer | `CursorRimStrength`, `CursorRimRadius` |
| See-through terminal | `background-opacity` in `ghostty/.config/ghostty/style.ghostty`, and the two opacities in `kde/.config/klassy/windecopresetsrc` |
| Darkness of the dock and popups | `tint()` in `setup/theme.py`, then run it |

The Plasma theme's corners must match the effect. After changing `SquircleExponent`,
`DockCornerRadius` or `TopCornerRadius`, change them in `setup/theme.py` and run it.
`MenuCornerRadius` goes with `FrameCustomCornerRadius` in `klassyrc`.

`ClearEdgeBars` only exists in this build. `setup/clear-bars.patch` adds it, and makes
`RefractionExcludeWindows` apply to application windows only.

## Sources

- Effect: [AndyKaslana's fork](https://github.com/AndyKaslana/kwin-effects-glass) of
  [kwin-effects-glass](https://github.com/4v3ngR/kwin-effects-glass), GPL-3.0.
- Buttons, task and list highlights in the Plasma theme:
  [WhiteSurLiquid](https://github.com/vinceliuice/WhiteSur-kde), GPL-3.0.
- Icons and cursor: [MacTahoe](https://github.com/vinceliuice/MacTahoe-icon-theme), GPL-3.0.
- Wallpaper: [MacTahoe-kde](https://github.com/vinceliuice/MacTahoe-kde).
- Window buttons: based on Klassy's Eaten Fruits preset.
