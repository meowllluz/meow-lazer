# meow-lazer (meow!Lazer) — the Meow Linux shell

A Quickshell desktop shell styled after **osu!lazer** (toolbar, buttons, logo, timings and
easing curves are taken from `ppy/osu` and `ppy/osu-framework` sources). Part of
[Meow Linux](https://github.com/meowllluz/meow-linux).

*by AI agent*

## What's inside

| part | file | notes |
|---|---|---|
| top bar | `Bar/Bar.qml`, `Bar/SystemStats.qml`, `Components/ToolbarButton.qml` | Meow Linux design (`Theme/Meow.js`, from `DESIGN.md`): ink strip `#14110F` with a hairline bottom border, muted icons that turn pink on hover/active, sticky pink glow on the opened overlay. Left: settings + home (opens launcher) + numbered workspaces from Hyprland (active = accent + 16×2 underline). Right: system counters strip (ram | cpu | gpu temp | vram | battery on laptops), music button with volume bar (scroll = volume), user + avatar tile, analog+digital clock, bell with unread badge |
| settings drawer | `Drawers/SettingsDrawer.qml` | slides from the left: 600 ms OutQuint slide + 300 ms OutQuint fade (SettingsPanel.cs), sidebar 170 + content 400, OverlayColourProvider(Purple) colours; content is a stub |
| notifications | `Notifications/NotificationHost.qml`, `NotificationCard.qml` | toast tray top-right: 2500 ms / 12000 ms important, hover pauses, drag with rubber band (right = into the list, left = dismiss), click = dismiss; entries carry stable ids so append/forward/dismiss actually remove the right card |
| control center | `Drawers/ControlCenter.qml` | footer of the notifications drawer, 4 tiles (2×2, surface plates + hairline borders, accent border + glow on hover): **power** (expands to lock / power off / sleep / reboot), **power mode** (cycles power-profiles-daemon profiles), **network** (wi-fi toggle + NetworkManager scan list via nmcli, password prompt, bluetooth toggle + paired devices via bluetoothctl), **quick** (glyph from `settings.json` → `quickGlyph`, bounces on click) |
| volume OSD | `Osd/Osd.qml`, `Osd/VolumeMeter.qml` | left full-height ink gradient; master meter 140 (label `master`, pink accent) + one 100 px meter per app playing sound (`media.class == Stream/Output/Audio`, warm paper colour) — every pipewire node is tracked so the properties load; ring via `QtQuick.Shapes` (bottom start, clockwise, 270° at 100%), `MAX` at ≥99.5%, hairline mute button; hover/selected = scale 1.04 + blurred glow halo (pink for master, paper for apps); wheel/drag adjusts (accel ×1.8, max ×5); shows on any volume change (volume keys / wpctl), hides 1 s later; `wpctl` fallback when the quickshell write silently fails |
| launcher | `Launcher/Launcher.qml` | compact bottom-attached line-art drawer (620 wide), two modes on Tab: **apps** (rows on hairline plates, selected = accent border, bottom strip `> search` with hairline underline) and **wallpapers** (preview, ← → arrows / buttons, Enter applies; all monitors or this screen) |
| now playing | `Player/NowPlaying.qml` | NowPlayingOverlay.cs: 400×130 panel, cover background, MPRIS title/artist, shuffle/prev/play/next/menu, yellow progress bar (hover 5→10 px), 500 ms OutQuint fade + OutElasticHalf zoom |
| bar gradient | `Bar/BarGradient.qml` | 80 px (×scale) dark-to-transparent gradient below the bar on hover, 2500 ms OutQuint in / 200 out, click-through (`mask: Region {}`) |
| triangles | `Components/TrianglesBackground.qml` | animated Triangles.cs port behind the ruleset tabs |
| OSD | `Osd/Osd.qml` | bottom-centre pill for volume/mute |
| notifications | `Notifications/NotificationHost.qml`, `NotificationCard.qml` | toast tray top-right: 2500 ms / 12000 ms important, hover pauses, drag with rubber band (right = into the list, left = dismiss), click = dismiss; entries carry stable ids so append/forward/dismiss actually remove the right card |
| control center | `Drawers/ControlCenter.qml` | footer of the notifications drawer, 4 tiles (2×2, surface plates + hairline borders, accent border + glow on hover): **power** (expands to lock / power off / sleep / reboot), **power mode** (cycles power-profiles-daemon profiles), **network** (wi-fi toggle + NetworkManager scan list via nmcli, password prompt, bluetooth toggle + paired devices via bluetoothctl), **quick** (glyph from `settings.json` → `quickGlyph`, bounces on click) |
| theme | `State/State.qml`, `theme/templates/` | matugen pipeline: wallpaper → `Theme/Palette.js` + app themes |
| animation | `Theme/OsEasing.js`, `Components/OsuAnim.qml` | exact osu easing curves, `*.run(value, ms, easing)` like `ScaleTo()` |
| wallpaper | `Wallpaper/Wallpaper.qml`, `scripts/hypr-cursor.py` | background-layer window per monitor: wallpaper image, osu `ParallaxContainer` math (amount 0.02, scale 1.02, `1 - 0.999^|rel|` saturation, 100 ms cursor smoothing), slides sideways when notifications / settings open (500 ms); cursor position polled from Hyprland's command socket by one helper process |
| settings | `Drawers/SettingsDrawer.qml`, `Components/FilePicker.qml` | narrow left panel (500) with collapsible animated groups: appearance (wallpaper grid + folder picker, avatar via file picker, parallax/all-monitors, brightness + backend), system (embedded control center), shell (clock seconds, stats strip, layout OSD, toast time, quick tile glyph, desktop clock), theme (palette scheme chips, auto-theme, 25 matugen templates with toggles, apply) |
| brightness | `SunDim.qml`, `Osd/BrightnessMeter.qml` | backends: `ddcutil` (external monitors over DDC/CI), `brightnessctl` (laptop backlight), `dim` (software veil); auto-detect at start or pick one in settings; values are applied 180 ms after the last change; ring OSD; IPC `brightnessUp` / `brightnessDown` |
| palette | `Theme/MeowColors.qml` | live shell palette: parses matugen's `Theme/Palette.js` and maps material roles onto the shell tokens (bg=surface, cards=surfaceContainerLow/High, borders=outlineVariant, text=onSurface, accent=primary); every colour in the shell is bound to it, so a wallpaper change recolours everything instantly; fallback = DESIGN.md tokens |
| desktop clock | `Wallpaper/DesktopClock.qml` | text widget on the wallpaper (Bottom layer, input masked to the clock box): custom Qt date format (literal `\n` = new line), font, palette colour role, size, position by sliders or by dragging on the desktop |
| OSD | `Osd/Osd.qml`, `Osd/VolumeMeter.qml`, `Osd/BrightnessMeter.qml` | volume (master + per-app), brightness (ring), keyboard layout plate (us/ru, from Hyprland `activelayout` via `scripts/hypr-events.py`) |
| design tokens | `Theme/Meow.js` | `DESIGN.md` palette (bg/surface/surface-2/border/text/muted/accent/accent-fill), Google Sans + Google Sans Code, radii 28/16/12/8, cubic-bezier easings (std/emph/spring/in) |

## Requirements

- `quickshell` (extra), `matugen` (extra)
- `Symbols Nerd Font` for icons, `Google Sans` + `Google Sans Code` fonts (site typography)
- `power-profiles-daemon` (power mode tile), `networkmanager` (`nmcli`), `bluez` (`bluetoothctl`)
- `python3` (bar counters, Hyprland cursor/event helpers), `brightnessctl` / `ddcutil` (brightness backends)
- `Hyprland` optional: workspace buttons appear when `Hyprland` is connected

## Run

```sh
qs -p ~/meowlinux/meow-dotfiles/meow-lazer/quickshell   # from the repo
# after `meow dots`:  qs -c meow-lazer
```

IPC (binds, scripts):

```sh
qs -c meow-lazer ipc call meow-lazer toggleLauncher
qs -c meow-lazer ipc call meow-lazer toggleSettings
qs -c meow-lazer ipc call meow-lazer applyTheme
qs -c meow-lazer ipc call meow-lazer setFont "Inter"
qs -c meow-lazer ipc call meow-lazer osd 0.65
```

## Theming (matugen)

Settings live in `~/.config/meow-lazer/settings.json`: `font`, `wallpaper`, `source`
(`wallpaper` or `color`), `color`, `mode` (`dark`/`light`), `scheme`, and a boolean per
template. On first start the wallpaper is probed from `~/Pictures/wp/wp*.png`, falling
back to any image in `~/Pictures/wp`.

"Apply" builds `~/.cache/meow-lazer/matugen.toml` from the settings and runs `matugen`; only
enabled templates are rendered.

| template | output | hook up once |
|---|---|---|
| (always) `Palette.js.in` | `<shell>/Theme/Palette.js` | — |
| `kitty.conf.in` | `~/.config/kitty/themes/meow.conf` | `include themes/meow.conf` in kitty.conf |
| `gtk3.css.in` | `~/.config/gtk-3.0/meow.css` | `@import url("meow.css");` in gtk.css |
| `gtk4.css.in` | `~/.config/gtk-4.0/meow.css` | `@import url("meow.css");` in gtk.css |
| `btop.theme.in` | `~/.config/btop/themes/meow.theme` | pick `meow` in btop settings |
| `helix.toml.in` | `~/.config/helix/themes/meow.toml` | `theme = "meow"` in helix config.toml |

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

## meow-lazer additions

- **tray**: `Bar/Tray.qml` — StatusNotifierItem icons in the bar (left click activates, right click / menu-only items open their DBus menu, wheel scrolls).
- **mute tile**: the 4th control-center tile toggles DND — notifications skip the toast and only land in the list (`settings.dnd`).
- **launcher**: `list` or `icon grid` (settings → shell → launcher); wallpapers mode keeps the app list on top and a rectangular preview below with a sliding transition; wallpaper switch on the desktop slides the new image in over the old from a random side (settings → appearance → wallpaper motion → switch animation).
- **desktop widgets**: clock and the new **audio visualizer** (cava, `Wallpaper/DesktopVisualizer.qml` + `scripts/cava-bridge.py`): styles bars / dots / blocks, bar count, width, bar height, colour role, X/Y; both can be locked against dragging (`settings.widgetsLocked`).
- **hot corners**: `Bar/HotCorner.qml` — 7 px overlay surfaces at the top corners (settings / notifications), compositor-agnostic, off by default.
- **user menu**: `Bar/UserMenu.qml` — click the user widget (prefix text configurable) → lock session / log out.
- **layout OSD**: `Osd/LayoutOsd.qml` — small plate top-center under the bar.
- **wavy progress** in the player (material style), canvas sine wave.
- **session state**: `scripts/hypr-state.py` streams workspaces / fullscreen / layout; switching workspaces falls back to `niri msg` and `swaymsg`; wall parallax stops while a fullscreen window is active.
- **bar layer**: `top` or `overlay` (settings → shell → bar).
- **matugen theme on/off**: off (default) = DESIGN.md tokens, on = palette from the wallpaper; scheme chips stay.
- **settings**: section headings with hairlines, linear blocks in all sections, resets to the first page on open; system has power buttons, power-mode chips and full wi-fi / bluetooth managers (`Components/NetSettings.qml`, rescan buttons right in the header of each list).
- **templates**: all matugen-themes templates except shell replacers — includes pywalfox (`~/.cache/wal/colors.json` + `pywalfox update` post hook), firefox profile `chrome/colors.css` + website css (youtube/github/bitwarden), aerc, clipse, ghostwriter, heroic, hyprwat, kvantum (kvconfig + svg), micro, niri, opencode, PrismLauncher, discord system24, vivaldi, windows terminal, wine, zen (chrome + content), plus the earlier kitty/gtk/btop/helix/alacritty/cava/foot/ghostty/neovim/qt6ct/yazi/zathura/tmux/wezterm/zed/vencord/spicetify/starship/rmpc/television/telegram/hyprland/luciole/hermes.
- **rename**: the shell is `meow-lazer` (site/readme name: meow!Lazer); config dir `~/.config/meow-lazer`, IPC `qs ... ipc call meow-lazer …`, generated themes are named `meow.*`, the Hermes skin is `~/.hermes/skins/meow.yaml` (`hermes config set display.skin meow`).
