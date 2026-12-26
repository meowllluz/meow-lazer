# dots — the Meow Linux shell

A Quickshell desktop shell styled after **osu!lazer** (toolbar, buttons, logo, timings and
easing curves are taken from `ppy/osu` and `ppy/osu-framework` sources). Part of
[Meow Linux](https://github.com/meowllluz/meow-linux).

*by AI agent*

## What's inside

| part | file | notes |
|---|---|---|
| top bar | `Bar/Bar.qml` | osu!lazer toolbar 1:1: 40 px, left = settings (56) + home (56, opens launcher) + 4 ruleset tabs as clickable workspaces (40 each, active `#00FFAA`, 18×3 pill line 500 ms OutElasticQuarter), right = stub buttons (news…dashboard, music + volume bar, `Guest` + 32 px avatar, analog+digital clock with "в игре", bell with badge). Everything else is a visual stub. |
| launcher | `Launcher/Launcher.qml` | search box (OsuTextBox 40 px, radius 5) + app list with theme icons, `↑ ↓ enter esc` |
| tooltips | `Bar/TooltipHost.qml` | ToolbarButton tooltips: 22 bold title + 16 sub below the hovered button (5 px offset); workspace tabs show just 1/2/3/4 |
| settings drawer | `Drawers/SettingsDrawer.qml` | slides from the left: 600 ms OutQuint slide + 300 ms OutQuint fade (SettingsPanel.cs), sidebar 170 + content 400, OverlayColourProvider(Purple) colours; content is a stub |
| notifications | `Notifications/NotificationHost.qml`, `Notifications/NotificationCard.qml`, `Drawers/NotificationsDrawer.qml` | `NotificationOverlay.cs`: right slide-in panel (WIDTH 320, 600 ms OutQuint + 300 ms OutQuint fade), sections with `NOTIFICATIONS n` header + `CLEAR ALL`, cards per `Notification.cs` (radius 6 Background3, 40 px icon tile, 28 px check button, green unread light, 400 ms OutQuint autosize), newest appended at the bottom like the game, toasts top-right (2500 ms / 12000 ms important, hover pauses, drag with rubber band: right forwards into the list, left flings it away), unread count on the bell badge, mark-all-read on close; fed by the D-Bus notification server |
| volume OSD | `Osd/Osd.qml`, `Osd/VolumeMeter.qml` | `VolumeOverlay.cs`: left full-height overlay with a 300 px black gradient; master meter 140 px (`PinkDarker`) + 100 px `BlueDarker` meters for every pipewire stream; ring drawn with `QtQuick.Shapes` (no canvas): band 0.75–0.78 of the diameter starting at the bottom clockwise, value text 0.16×circle, `MAX` at 100%, MuteButton under the number, label pills; hover selects (scale 1.04 OutExpo + glow), wheel/drag adjusts (acceleration ×1.8 per scroll, max ×5); appears on any volume change (volume keys / wpctl too), hides 1 s after the last change; if quickshell's pipewire write silently no-ops (device-backed sink without loaded props) it falls back to `wpctl set-volume` |
| launcher | `Launcher/Launcher.qml` | centered 720×520 panel over a dim in the toolbar palette (`#191919`, field `#1e1e1e` → focused `#282828` with `#00ffaa` border, hover = additively lightened gray, highlight `#00ffaa` bold crossfade 80 ms); 56 px rows with a 40 px icon plate (radius 6, Gray(40)) and 28 px icon, 20 px names; opens top→bottom with the settings curves (600 ms OutQuint + 300 ms OutQuint fade), closes on click outside |
| now playing | `Player/NowPlaying.qml` | NowPlayingOverlay.cs: 400×130 panel, cover background, MPRIS title/artist, shuffle/prev/play/next/menu, yellow progress bar (hover 5→10 px), 500 ms OutQuint fade + OutElasticHalf zoom |
| bar gradient | `Bar/BarGradient.qml` | 80 px (×scale) dark-to-transparent gradient below the bar on hover, 2500 ms OutQuint in / 200 out, click-through (`mask: Region {}`) |
| triangles | `Components/TrianglesBackground.qml` | animated Triangles.cs port behind the ruleset tabs |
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
- opening a blocking overlay dims the screen behind it: `ScreenContainer.FadeColour(OsuColour.Gray(0.5f), 500, OutQuint)` (`osu.Game/OsuGame.cs`) — a 50% black rect with the same timing in QML
- toolbar overlay buttons turn Carmine (`#ff0542` opacity 180, additive) while their overlay is open — 200 ms OutQuint (ToolbarOverlayToggleButton.cs); in QML it's approximated as `#cd1d48`
- the bar is laid out in osu!'s 40 px space and scaled by `T.uiScale = 1.475` (the 40 px toolbar renders 59 px on a 2560×1440 screen)
- workspaces: Hyprland 0.56+ uses Lua dispatchers — `hl.dsp.focus({ workspace = N })` (old `workspace N` fails); mouse wheel over the tabs cycles `e+1`/`e-1`
- the clock has a fixed width (lazer: `With(fixedWidth: true)`): width pinned to `88:88:88`, text centred — ticking digits never move the bar
- volume bar: `Pipewire.defaultAudioSink.audio.volume` only updates with `PwObjectTracker { objects: [Pipewire.defaultAudioSink] }`
- scrolling anywhere over the music toolbar button adjusts the master volume and shows the volume OSD (ToolbarMusicButton.OnScroll: focus master + expand the volume bar 3→6 px for 1 s, 500 ms OutQuint); the toolbar hover gradient uses a `HoverHandler` so child buttons don't steal the hover
- the now-playing progress interpolates MPRIS position locally (200 ms timer) and resyncs on `positionChanged`
- bar colours: `Theme/OsColors.js` (`#191919` Gray(0.1), selector `#1e1e1e` + triangles, hover `Gray(80).Opacity(180)` additive ≈ white 0.245, flash ≈ white 0.435)
- the osu! icon font is proprietary (osu-resources, CC BY-NC, bitmap); toolbar icons use the closest Symbols Nerd Font (MDI outline) glyphs, the 4 ruleset icons are redrawn in `Components/RulesetIcon.qml`
- palette roles: `osu.Game/Graphics/OsuColour.cs` (osu! brand colours stay fixed: `osuPink #ff66ab`, `osuYellow #ffcc22`, …)

## License

GPL-2.0 (`LICENSE`).
