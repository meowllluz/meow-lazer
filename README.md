# meow-lazer (meow!Lazer) — the Meow Linux shell

A Quickshell desktop shell for Meow Linux: ink line-art look built on the `DESIGN.md` tokens
(default palette), optional full palette from the current wallpaper via `matugen`.
Top bar, launcher, notifications + control center, settings, OSDs, lock screen, wallpaper layer
with desktop widgets (clock, cava visualizer) and a session menu.

The look is Meow Linux's own (line-art from `DESIGN.md`). Animations and some of the ideas —
easing curves, motion of the toolbar, panels, OSDs and the wallpaper parallax — are taken from the
sources of [osu!lazer](https://github.com/ppy/osu) and osu-framework; the shell is not a port or a
reskin of it.

*by AI agent*

## Requirements

Runtime tools the shell calls (none are hard-linked; missing ones simply turn their feature off):

| tool | used for |
|---|---|
| `quickshell` (0.3+, Qt 6.8+) | the shell itself |
| `matugen` | palette from the wallpaper / theme colour (optional — default is the static DESIGN.md palette) |
| `python3` | bar counters (`scripts/sysinfo.py`), Hyprland helpers (`hypr-cursor.py`, `hypr-events.py`, `hypr-state.py`), cava bridge (`cava-bridge.py`) |
| `cava` | audio visualizer widget |
| `nmcli` (NetworkManager) | wi-fi panel in the control center and settings |
| `bluetoothctl` (bluez) | bluetooth panel |
| `wpctl` (pipewire / wireplumber) | volume fallback + volume OSD feed |
| `brightnessctl` and/or `ddcutil` | brightness backends (backlight / DDC/CI monitors; `dim` software veil otherwise) |
| `loginctl`, `systemctl` | lock / sleep / log out / reboot / power off |
| `hyprctl` (optional) | workspaces, cursor parallax, fullscreen detection — falls back to `niri msg` / `swaymsg`, and local workspace highlight without any compositor |
| `PAM` (`/etc/pam.d/login`) | lock screen password check |
| `otf-google-sans` / `ttf-google-sans-code` + a Nerd Font (icons) | fonts: UI uses Google Sans, mono labels Google Sans Code, icons `Symbols Nerd Font` |
| `matugen` templates (optional tools): `kitty`, `alacritty`, `foot`, `ghostty`, `helix`, `neovim`, `tmux`, `zellij`, `btop`, `cava`, `yazi`, `zathura`, `wezterm`, `zed`, `qt6ct`, `kvantum`, `gtk3/4`, `aerc`, `mcfly`, `micro`, `niri`, `sway`, `mangowc`, `labwc`, `cosmic`, `gnome-shell`, `PrismLauncher`, `spicetify`, `starship`, `rmpc`, `television`, `telegram`, `Vencord`/`system24`, `vivaldi`, `wine`, `zen`, `pywalfox`, `firefox`, `obs`, `obsidian`, `hermes-desktop` skin, `luciole` | each is a toggle in settings → theme → matugen templates; enabled ones are rendered when the theme is applied |

## Install

From the meta recipe (recommended):

```sh
doas meta sync && doas meta install meow-lazer      # recipe: meta-base/recipes/meow-lazer.toml
```

The recipe installs the shell into `/usr/share/meow-lazer/quickshell` and a small launcher
`/usr/bin/meow-lazer` that forwards arguments to `qs`:

```sh
meow-lazer                                  # start the shell
meow-lazer ipc call meow-lazer toggleLauncher
```

Run it from git without installing:

```sh
qs -p ~/…/meow-lazer/quickshell
qs -p ~/…/meow-lazer/quickshell ipc call meow-lazer toggleLauncher
```

Start it on login from Hyprland (`~/.config/hypr/conf/autostart.lua`):

```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("meow-lazer")               -- or: qs -p /path/to/quickshell
end)
```

Config/settings live in `~/.config/meow-lazer/settings.json`, generated themes are named
`meow.*`, the Hermes Desktop skin is `~/.hermes/skins/meow.yaml`.

## What's inside

| part | files | notes |
|---|---|---|
| top bar | `Bar/Bar.qml`, `Bar/SystemStats.qml`, `Bar/AnalogClock.qml`, `Bar/Tray.qml`, `Bar/UserMenu.qml`, `Bar/HotCorner.qml`, `Components/ToolbarButton.qml` | settings + home buttons, workspace dots (Hyprland via `scripts/hypr-state.py`, niri/sway fallbacks), system tray (StatusNotifierItem), system counters (ram, cpu, gpu temp, vram, battery), music button with volume bar, user widget (prefix + name + round avatar, click opens lock / log out menu), analog + digital clock, notification bell with unread badge |
| launcher | `Launcher/Launcher.qml` | bottom drawer, Tab switches modes: **apps** (list or icon grid with plates, bottom `> search` strip, all keys captured) and **wallpapers** (grid of rectangular previews, arrows select, Enter/click applies, stays open for several applies). Typing works without a focused TextInput. |
| notifications | `Notifications/NotificationHost.qml`, `NotificationCard.qml`, `Drawers/NotificationsDrawer.qml` | toasts top-right with hover pause, drag (right = into the list, left = dismiss), stable ids; drawer with always-visible title, cards and the control center footer |
| control center | `Drawers/ControlCenter.qml` | 2×2 tiles: power (lock / log out / sleep / reboot / power off), power profile (power-profiles-daemon), network (wi-fi + bluetooth lists, password prompt, rescan), mute (DND: notifications go straight to the list) |
| settings | `Drawers/SettingsDrawer.qml`, `Components/FilePicker.qml`, `Components/NetSettings.qml` | narrow left panel, sections appearance / system / shell / theme, collapsible groups, file picker for avatar and wallpaper folder, full wi-fi/bluetooth managers, power commands per action, launcher look, desktop widgets (clock + visualizer, lock), hot corners, bar layer, user prefix, notifications, matugen theme toggle + scheme + template toggles |
| OSDs | `Osd/Osd.qml`, `Osd/VolumeMeter.qml`, `Osd/BrightnessMeter.qml`, `Osd/LayoutOsd.qml`, `Osd/SessionOsd.qml`, `Osd/LockScreen.qml`, `SunDim.qml` | volume (master + per-app streams, ring meters, hover glow, wheel/drag, reacts to any pipewire volume change), brightness ring, small layout plate under the bar, big log-out plate, lock screen; software dim veil when there is no hardware backlight |
| lock screen | `Osd/LockScreen.qml` | active wallpaper blurred with a MultiEffect (pure GPU effect, no files written), clock + date, avatar, “SESSION LOCKED”, password field; PAM (`login`) check; one window per monitor |
| wallpaper | `Wallpaper/Wallpaper.qml`, `Wallpaper/DesktopClock.qml`, `Wallpaper/DesktopVisualizer.qml` | one Background-layer window per monitor: slight zoom + parallax that follows the pointer, slides when panels open, paused while a fullscreen window is active; new wallpaper slides in over the old from a random side (toggle); desktop clock (format, font, palette colour, size, X/Y by sliders or drag); cava visualizer (bars / dots / blocks, bar count, width, height, colour, gravity + bounce physics) — widgets can be locked |
| player | `Player/NowPlaying.qml` | MPRIS card: cover, title/artist, wavy material progress (click seeks), shuffle/prev/play/next |
| theme | `Theme/MeowColors.qml`, `Theme/Meow.js`, `Theme/Palette.js`, `theme/templates/*` | every colour in the shell is bound to the `MeowColors` singleton. Off: DESIGN.md tokens. On: material roles parsed from `Theme/Palette.js`, which matugen renders from the wallpaper. 40+ matugen templates are bundled (see `theme/templates/apps`, `theme/templates/websites`) |

## IPC

`ipc call meow-lazer <command> [args…]`. With the repo checkout:
`qs -p /path/to/quickshell ipc call meow-lazer <command>`; installed: `meow-lazer ipc call meow-lazer <command>`.

### Windows and panels

| command | what it does |
|---|---|
| `toggleLauncher` | open/close the launcher in apps mode (always resets to apps) |
| `toggleLauncherWall` | open/close the launcher in wallpapers mode (one-shot: next open is apps) |
| `closeLauncher` | close the launcher |
| `launcherQuery <text>` | set the launcher search query |
| `toggleSettings` | open/close the settings drawer |
| `toggleNotifications` | open/close the notifications drawer (with control center) |
| `togglePlayer` | open/close the now-playing card |
| `toggleOverlay <name>` | generic: `settings` / `notifications` / `player` |
| `toggleUserMenu` | open/close the user dropdown (lock session / log out) |
| `closePanels` | close launcher, settings, notifications, player and the user menu |

### Session, lock, power

| command | what it does |
|---|---|
| `lock` | show the lock screen (or run `settings.cmdLock` if set) |
| `unlock` | hide the lock screen (no password check — for scripts/tests) |
| `session <kind>` | `lock` (same as `lock`) or `logout` (log-out OSD, then log out) |
| `runPower <name>` | run the configured power action: `lock`, `sleep`, `logout`, `reboot`, `poweroff` |
| `setCmd <name> <command>` | set the command for `lock` / `sleep` / `logout` / `reboot` / `poweroff` (empty = built-in) |
| `osd` | show the volume OSD |
| `volume <notches>` | change master volume by notches (e.g. `volume 1.5` or `volume -1`) |

### Wallpaper and theme

| command | what it does |
|---|---|
| `setWallpaper <path> <all>` | apply a wallpaper (`all` = every monitor, otherwise the passed/current screen) |
| `randomWallpaper` | apply a random image from the wallpaper folder |
| `refreshWallpapers` | re-scan the wallpaper folder |
| `setWallpaperDir <path>` | change the wallpaper folder (settings `wallpaperDir`) |
| `setWallpaperMotion <bool>` | wallpaper parallax (pointer-follow) on/off |
| `setWallpaperAll <bool>` | apply wallpaper changes to all monitors |
| `setWallAnim <bool>` | slide-in animation when the wallpaper changes |
| `applyTheme` | re-run matugen with the current settings (writes `Theme/Palette.js` + enabled templates) |
| `setThemeEnabled <bool>` | use the wallpaper palette (`true`) or the static DESIGN.md palette (`false`) |
| `setScheme <scheme>` | matugen scheme: `scheme-tonal-spot`, `scheme-content`, `scheme-expressive`, `scheme-fidelity`, `scheme-vibrant`, `scheme-monochrome`, `scheme-neutral`, `scheme-rainbow`, `scheme-fruit-salad`, `scheme-smart` |
| `setAutoTheme <bool>` | re-run matugen whenever a wallpaper is applied |
| `setFont <family>` | UI font family |

### Bar, launcher, widgets

| command | what it does |
|---|---|
| `setBarLayer <layer>` | wlr layer of the bar: `top` or `overlay` |
| `setUserPrefix <text>` | text before the user name in the bar |
| `setLauncherView <view>` | launcher apps mode: `list` or `grid` |
| `setOsdLayout <bool>` | show the keyboard-layout plate |
| `layout <code>` | show the layout plate with the given text (e.g. `ru`) |
| `setWidgetsLocked <bool>` | lock desktop widgets (no dragging) |
| `setHotCorners <bool>` | hot corners on/off (top-left settings, top-right notifications) |
| `clockEnabled <bool>` | desktop clock widget on/off |
| `clockFormat <fmt>` | clock format (`Qt.formatDateTime` tokens, `\n` = new line) |
| `clockFont <family>` | clock font |
| `clockSize <px>` | clock font size |
| `clockRole <role>` | clock colour role: `text`, `accent`, `muted` |
| `clockPos <x> <y>` | move the clock widget (px) |
| `setVisEnabled <bool>` | audio visualizer widget on/off |
| `setVisMode <mode>` | visualizer style: `bars`, `dots`, `blocks` |
| `setVisBars <n>` | number of bars (4..128) |
| `setVisWidth <px>` / `setVisHeight <px>` | widget width / tallest bar height |
| `setVisRole <role>` | visualizer colour role: `accent`, `text`, `muted` |
| `setVisGravity <n>` | gravity 5..100 |
| `setVisBounce <n>` | bounce strength 10..200 (%) |
| `visPos <x> <y>` | move the visualizer widget |
| `setDnd` → `toggleDnd` | mute notifications (skip toasts, list only) |

### Misc

| command | what it does |
|---|---|
| `setBrightness <0..100>` | set brightness through the active backend (`ddcutil` / `brightnessctl` / `dim`) |
| `setBrightnessBackend <auto\|ddc\|backlight\|dim>` | pick the brightness backend |
| `brightnessUp` / `brightnessDown` | ±5 % |
| `setAvatar <path>` | avatar image (empty clears it) |
| `setUnread <n>` | set the notification badge count |
| `setBarHover <bool>` | darken the strip under the bar (used by hover scripts) |
| `testNote <summary> <body>` | push a test notification |

## settings.json (`~/.config/meow-lazer/settings.json`)

Written by the shell on every change; delete the file to return to defaults.

| key | default | meaning |
|---|---|---|
| `font` | `Google Sans` | UI font |
| `wallpaper` | `""` (auto: first `wp*.png` in `~/Pictures/wp`) | wallpaper path |
| `wallpaperDir` | `""` = `~/Pictures` | folder scanned for wallpapers |
| `wallpaperMotion` / `wallpaperAll` | `true` | parallax / apply to all monitors |
| `wallAnim` | `true` | slide-in wallpaper switch animation |
| `themeEnabled` | `false` | `false` = DESIGN.md palette, `true` = palette from the wallpaper |
| `scheme` / `autoTheme` | `scheme-tonal-spot` / `true` | matugen scheme / re-run on wallpaper change |
| `brightness` / `brightnessBackend` | `100` / `auto` | brightness value / backend |
| `avatar`, `userPrefix` | `""` | avatar image, text before the user name |
| `clockSeconds`, `showStats` | `true` | bar clock seconds, system counters strip |
| `dnd`, `toastMs` | `false`, `2500` | mute toasts / toast lifetime |
| `osdLayout` | `true` | layout OSD |
| `launcherView` | `list` | `list` or `grid` |
| `barLayer` | `top` | `top` or `overlay` |
| `widgetsLocked`, `hotCorners` | `false` | lock desktop widgets / hot corners |
| `clockEnabled` … `clockY` | off | desktop clock widget |
| `visEnabled` … `visY` | off | audio visualizer widget |
| `cmdLock` … `cmdPoweroff` | `""`, `systemctl suspend`, `""`, `systemctl reboot`, `systemctl poweroff` | power commands (empty = built-in) |
| `kitty`, `gtk3`, `btop`, … | false (kitty/gtk/btop/helix/luciole/hermes/hyprland true) | matugen template switches, key = template key from the settings list |

## Matugen templates

`theme/templates/` holds our own templates (`kitty.conf.in`, `gtk3.css.in`, `gtk4.css.in`,
`btop.theme.in`, `helix.toml.in`, `Palette.js.in`) and `apps/` + `websites/` taken from
[InioX/matugen-themes](https://github.com/InioX/matugen-themes) (except shell-replacing ones):
alacritty, cava, foot, ghostty, neovim, qt6ct, yazi, zathura, tmux, wezterm, zed, vencord css,
spicetify, starship, rmpc, television, telegram, hyprland (lua), aerc, clipse, colors.css,
ghostwriter, heroic, hyprwat, kvantum (kvconfig + svg), micro, niri, opencode, PrismLauncher,
system24, vivaldi, windows terminal, wine, zen, mcfly, steam, zellij, labwc, cosmic (with
post-script), sway, mangowc, **OBS** (`obs.obt` → `~/.config/obs-studio/themes/meow.obt`),
**obsidian** (vault found automatically → `.obsidian/snippets/meow.css`), **pywalfox**
(`~/.cache/wal/colors.json` + `pywalfox update`), **firefox** (profile `chrome/colors.css` +
website css youtube/github/bitwarden), plus **Luciole** (`~/.config/luciole/colors.toml`) and the
**Hermes Desktop skin** (`~/.hermes/skins/meow.yaml` — enable with `hermes config set display.skin meow`).

Every output directory is created before matugen runs; every template can be toggled in
settings → theme → matugen templates.

## Notes

- Workspaces: Hyprland through `scripts/hypr-state.py` (events + hyprctl), switching also via
  `niri msg` and `swaymsg`; without a compositor the dots only highlight locally.
- The lock screen uses PAM config `login`; a wrong password clears the field and shows a hint.
- Brightness: `ddcutil` for DDC/CI monitors, `brightnessctl` for laptop backlights, `dim` as a
  software fallback.
- GNOME Shell / `swww` are not required; the wallpaper is the shell's own Background-layer window.

License: GPL-2.0.
