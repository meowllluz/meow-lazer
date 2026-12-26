# dots — the Meow Linux shell

A Quickshell desktop shell styled after **osu!lazer** (toolbar, buttons, logo, timings and
easing curves are taken from `ppy/osu` and `ppy/osu-framework` sources). Part of
[Meow Linux](https://github.com/meowllluz/meow-linux).

*by AI agent*

## What's inside

| part | file | notes |
|---|---|---|
| top bar | `Bar/Bar.qml` | 40 px `Toolbar.HEIGHT`, logo + workspaces on the left, status + clock + settings on the right |
| launcher | `Launcher/Launcher.qml` | search box (OsuTextBox 40 px, radius 5) + app list, `↑ ↓ enter esc` |
| settings | `Settings/SettingsWindow.qml` | sidebar with pink rule; "Общее" = interface font, "Цвета" = matugen templates on/off |
| OSD | `Osd/Osd.qml` | bottom-centre pill for volume/mute |
| notifications | `Notifications/NotificationHost.qml` | top-right cards (NotificationServer) |
| theme | `State/State.qml`, `theme/templates/` | matugen pipeline: wallpaper → `Theme/Palette.js` + app themes |
| animation | `Theme/OsEasing.js`, `Components/OsuAnim.qml` | exact osu easing curves, `*.run(value, ms, easing)` like `ScaleTo()` |

## Requirements

- `quickshell` (extra), `matugen` (extra)
- `Symbols Nerd Font` for icons
- any UI font (default `Google Sans`; changed in settings → "Общее")
- `Hyprland` optional: workspace buttons appear when `Hyprland` is connected

## Run

```sh
qs -p ~/meowlinux/meow-dotfiles/dots/quickshell   # from the repo
# after `meow dots`:  qs -c dots
```

IPC (binds, scripts):

```sh
qs -c dots ipc call dots toggleLauncher
qs -c dots ipc call dots toggleSettings
qs -c dots ipc call dots applyTheme
qs -c dots ipc call dots setFont "Inter"
qs -c dots ipc call dots osd 0.65
```

## Theming (matugen)

Settings live in `~/.config/dots/settings.json`: `font`, `wallpaper`, `source`
(`wallpaper` or `color`), `color`, `mode` (`dark`/`light`), `scheme`, and a boolean per
template. On first start the wallpaper is probed from `~/Pictures/wp/wp*.png`, falling
back to any image in `~/Pictures/wp`.

"Apply" builds `~/.cache/dots/matugen.toml` from the settings and runs `matugen`; only
enabled templates are rendered.

| template | output | hook up once |
|---|---|---|
| (always) `Palette.js.in` | `<shell>/Theme/Palette.js` | — |
| `kitty.conf.in` | `~/.config/kitty/themes/dots.conf` | `include themes/dots.conf` in kitty.conf |
| `gtk3.css.in` | `~/.config/gtk-3.0/dots.css` | `@import url("dots.css");` in gtk.css |
| `gtk4.css.in` | `~/.config/gtk-4.0/dots.css` | `@import url("dots.css");` in gtk.css |
| `btop.theme.in` | `~/.config/btop/themes/dots.theme` | pick `dots` in btop settings |
| `helix.toml.in` | `~/.config/helix/themes/dots.toml` | `theme = "dots"` in helix config.toml |

`gtk3/gtk4/btop/helix` templates are adapted from Noctalia (MIT). Matugen's `base16`
output is broken for image sources (accents collapse to the background tone), so the
terminal palette is derived from the M3 roles in `Palette.js` (`term[]`).

## Style constants (from osu!lazer sources)

- `Toolbar.HEIGHT = 40`, toolbar button 40×40, icon 20, `CornerRadius` 5 (button/field), 6 (toolbar), 10 (card)
- hover in 300 ms OutQuint / out 200 ms Out; click flash 50→800 ms (ToolbarButton)
- `OsuButton`: hover 0.2→0.1 alpha (40→800 ms), press scale 0.9 over 4000 ms OutQuint, release 1 over 1000 ms OutElastic
- `OsuLogo`: beat pulse −2 % over 60 ms then back over `beatLength·2` OutQuint; hover 1.1 OutElastic 500 ms
- easing: `Theme/OsEasing.js` (formulas from `osu.Framework/Graphics/Transforms/DefaultEasingFunction.cs`)
- palette roles: `osu.Game/Graphics/OsuColour.cs` (osu! brand colours stay fixed: `osuPink #ff66ab`, `osuYellow #ffcc22`, …)

## License

GPL-2.0 (`LICENSE`).
