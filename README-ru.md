# meow-lazer (meow!Lazer) — шелл Meow Linux

Шелл для рабочего стола Meow Linux на Quickshell: лайн-арт из `DESIGN.md` (палитра по умолчанию),
опционально — полная палитра от текущих обоев через `matugen`. Верхний бар, лаунчер, уведомления
и control center, настройки, OSD, локскрин, слой обоев с виджетами (часы, визуализатор cava) и меню
сессии.

Внешность — своя, лайн-арт из `DESIGN.md`. Анимации и часть идей (кривые плавности, движение
тулбара, панелей, OSD и параллакс обоев) взяты из исходников
[osu!lazer](https://github.com/ppy/osu) и osu-framework; шелл не является его портом или
перерисовкой.

*by AI agent*

## Зависимости

Утилиты, которые шелл вызывает (жёсткой привязки нет — без утилиты просто выключается её функция):

| утилита | зачем |
|---|---|
| `quickshell` (0.3+, Qt 6.8+) | сам шелл |
| `matugen` | палитра от обоев / цвета темы (опционально — по умолчанию статичная палитра DESIGN.md) |
| `python3` | счётчики в баре (`scripts/sysinfo.py`), хелперы Hyprland (`hypr-cursor.py`, `hypr-events.py`, `hypr-state.py`), мост cava (`cava-bridge.py`) |
| `cava` | виджет аудиовизуализатора |
| `nmcli` (NetworkManager) | wi-fi в control center и настройках |
| `bluetoothctl` (bluez) | панель bluetooth |
| `wpctl` (pipewire / wireplumber) | фолбэк громкости и поток данных для OSD громкости |
| `brightnessctl` и/или `ddcutil` | бэкенды яркости (подсветка / DDC/CI-мониторы; иначе программное затемнение `dim`) |
| `loginctl`, `systemctl` | lock / sleep / log out / reboot / power off |
| `hyprctl` (опционально) | рабочие пространства, курсорный параллакс, детект фуллскрина — есть фолбэки `niri msg` / `swaymsg`, без композитора просто локальный хайлайт |
| `PAM` (`/etc/pam.d/login`) | проверка пароля на локскрине |
| шрифты `Google Sans`, `Google Sans Code`, Nerd Font (`Symbols Nerd Font`) | UI / моно-подписи / иконки |
| для шаблонов matugen (опционально): `kitty`, `alacritty`, `foot`, `ghostty`, `helix`, `neovim`, `tmux`, `zellij`, `btop`, `cava`, `yazi`, `zathura`, `wezterm`, `zed`, `qt6ct`, `kvantum`, `gtk3/4`, `aerc`, `mcfly`, `micro`, `niri`, `sway`, `mangowc`, `labwc`, `cosmic`, `gnome-shell`, `PrismLauncher`, `spicetify`, `starship`, `rmpc`, `television`, `telegram`, `Vencord`/`system24`, `vivaldi`, `wine`, `zen`, `pywalfox`, `firefox`, `obs`, `obsidian`, скин Hermes Desktop, `luciole` | каждый — тумблер в настройках (theme → matugen templates); включённые рендерятся при применении темы |

## Установка

Из рецепта meta (рекомендуется):

```sh
doas meta sync && doas meta install meow-lazer      # рецепт: meta-base/recipes/meow-lazer.toml
```

Рецепт ставит шелл в `/usr/share/meow-lazer/quickshell` и маленький лаунчер `/usr/bin/meow-lazer`,
который просто прокидывает аргументы в `qs`:

```sh
meow-lazer                                  # запустить шелл
meow-lazer ipc call meow-lazer toggleLauncher
```

Запуск из репозитория без установки:

```sh
qs -p ~/…/meow-lazer/quickshell
qs -p ~/…/meow-lazer/quickshell ipc call meow-lazer toggleLauncher
```

Автозапуск в Hyprland (`~/.config/hypr/conf/autostart.lua`):

```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("meow-lazer")               -- или: qs -p /path/to/quickshell
end)
```

Настройки — `~/.config/meow-lazer/settings.json`, генерируемые темы называются `meow.*`, скин
Hermes Desktop — `~/.hermes/skins/meow.yaml`.

## Что внутри

| часть | файлы | описание |
|---|---|---|
| верхний бар | `Bar/Bar.qml`, `Bar/SystemStats.qml`, `Bar/AnalogClock.qml`, `Bar/Tray.qml`, `Bar/UserMenu.qml`, `Bar/HotCorner.qml`, `Components/ToolbarButton.qml` | кнопки настроек и дома, точки рабочих пространств (Hyprland через `scripts/hypr-state.py`, фолбэки niri/sway), трей (StatusNotifierItem), счётчики (ram, cpu, температура gpu, vram, батарея), кнопка музыки с полоской громкости, виджет пользователя (префикс + имя + круглый аватар, клик — меню lock / log out), аналоговые + цифровые часы, колокол с непрочитанными |
| лаунчер | `Launcher/Launcher.qml` | нижний ящик, Tab переключает режимы: **apps** (список или сетка иконок на подложках, снизу строка `> поиск`, весь ввод ловится на корне) и **wallpapers** (сетка прямоугольных превью, стрелки выбирают, Enter/клик применяет и лаунчер не закрывается). Поиск работает без фокусного TextInput |
| уведомления | `Notifications/NotificationHost.qml`, `NotificationCard.qml`, `Drawers/NotificationsDrawer.qml` | тосты справа сверху: пауза при ховере, свайп (вправо — в список, влево — закрыть), стабильные id; меню со всегда видимым заголовком, карточками и control center внизу |
| control center | `Drawers/ControlCenter.qml` | 4 плитки 2×2: питание (лок / выход / сон / ребут / выключение), режим питания (power-profiles-daemon), сеть (wi-fi + bluetooth, ввод пароля, rescan), mute (DND — уведомления сразу в список) |
| настройки | `Drawers/SettingsDrawer.qml`, `Components/FilePicker.qml`, `Components/NetSettings.qml` | узкая панель слева, разделы appearance / system / shell / theme, сворачиваемые группы, файл-пикер для аватара и папки обоев, полные менеджеры wi-fi/bluetooth, команды для кнопок питания, вид лаунчера, виджеты рабочего стола (часы + визуализатор, лок), горячие углы, слой бара, префикс имени, уведомления, тумблер matugen-темы + схема + шаблоны |
| OSD | `Osd/Osd.qml`, `Osd/VolumeMeter.qml`, `Osd/BrightnessMeter.qml`, `Osd/LayoutOsd.qml`, `Osd/SessionOsd.qml`, `Osd/LockScreen.qml`, `SunDim.qml` | громкость (мастер + потоки приложений, кольца, свечение на ховере, колесо/драг, реагирует на любое изменение громкости в pipewire), кольцо яркости, маленькая плашка раскладки под баром, большая плашка выхода, локскрин; программное затемнение, если нет аппаратной подсветки |
| локскрин | `Osd/LockScreen.qml` | активные обои, размытые через MultiEffect (только GPU-эффект, файлы не пишутся), часы + дата, аватар, «SESSION LOCKED», поле пароля; проверка через PAM (`login`); окно на каждом мониторе |
| обои | `Wallpaper/Wallpaper.qml`, `Wallpaper/DesktopClock.qml`, `Wallpaper/DesktopVisualizer.qml` | окно слоя Background на каждый монитор: лёгкий зум + параллакс за курсором, сдвиг при открытии панелей, пауза при фуллскрин окне; новая обойка выезжает поверх старой со случайной стороны (тумблер); часы на столе (формат, шрифт, роль цвета, размер, X/Y слайдерами или мышкой); визуализатор cava (bars / dots / blocks, число столбиков, ширина, высота, цвет, физика «гравитация» + «подскакивание»); виджеты можно залочить |
| плеер | `Player/NowPlaying.qml` | карточка MPRIS: обложка, название/исполнитель, волнистый прогресс (клик — seek), кнопки |
| тема | `Theme/MeowColors.qml`, `Theme/Meow.js`, `Theme/Palette.js`, `theme/templates/*` | все цвета шелла привязаны к синглтону `MeowColors`. Выкл: токены DESIGN.md. Вкл: material-роли из `Theme/Palette.js`, который matugen рендерит из обоев. В комплекте 40+ шаблонов matugen (`theme/templates/apps`, `theme/templates/websites`) |

## IPC

`ipc call meow-lazer <команда> [аргументы…]`. Из репозитория:
`qs -p /путь/к/quickshell ipc call meow-lazer <команда>`; установлено: `meow-lazer ipc call meow-lazer <команда>`.

### Окна и панели

| команда | что делает |
|---|---|
| `toggleLauncher` | открыть/закрыть лаунчер в режиме apps (всегда сбрасывает на apps) |
| `toggleLauncherWall` | открыть/закрыть лаунчер в режиме обоев (одноразово: следующее открытие — apps) |
| `closeLauncher` | закрыть лаунчер |
| `launcherQuery <текст>` | задать поисковый запрос лаунчера |
| `toggleSettings` | открыть/закрыть настройки |
| `toggleNotifications` | открыть/закрыть меню уведомлений (с control center) |
| `togglePlayer` | открыть/закрыть карточку плеера |
| `toggleOverlay <имя>` | универсально: `settings` / `notifications` / `player` |
| `toggleUserMenu` | открыть/закрыть дропдаун пользователя (lock session / log out) |
| `closePanels` | закрыть лаунчер, настройки, уведомления, плеер и меню пользователя |

### Сессия, лок, питание

| команда | что делает |
|---|---|
| `lock` | показать локскрин (или выполнить `settings.cmdLock`, если задан) |
| `unlock` | скрыть локскрин (без проверки пароля — для скриптов/тестов) |
| `session <kind>` | `lock` (как `lock`) или `logout` (OSD выхода, затем выход) |
| `runPower <имя>` | выполнить настроенное действие: `lock`, `sleep`, `logout`, `reboot`, `poweroff` |
| `setCmd <имя> <команда>` | задать команду для `lock` / `sleep` / `logout` / `reboot` / `poweroff` (пусто = встроенное) |
| `osd` | показать OSD громкости |
| `volume <notches>` | изменить мастер-громкость на notches (например `volume 1.5` или `volume -1`) |

### Обои и тема

| команда | что делает |
|---|---|
| `setWallpaper <path> <all>` | применить обойку (`all` = все мониторы, иначе текущий/переданный экран) |
| `randomWallpaper` | применить случайную обойку из папки |
| `refreshWallpapers` | пересканировать папку обоев |
| `setWallpaperDir <path>` | сменить папку обоев (`wallpaperDir`) |
| `setWallpaperMotion <bool>` | параллакс обоев (за курсором) вкл/выкл |
| `setWallpaperAll <bool>` | применять обои на все мониторы |
| `setWallAnim <bool>` | анимация выезда при смене обоев |
| `applyTheme` | перезапустить matugen с текущими настройками (перезаписывает `Theme/Palette.js` и включённые шаблоны) |
| `setThemeEnabled <bool>` | палитра от обоев (`true`) или статичная из DESIGN.md (`false`) |
| `setScheme <scheme>` | схема matugen: `scheme-tonal-spot`, `scheme-content`, `scheme-expressive`, `scheme-fidelity`, `scheme-vibrant`, `scheme-monochrome`, `scheme-neutral`, `scheme-rainbow`, `scheme-fruit-salad`, `scheme-smart` |
| `setAutoTheme <bool>` | пересчитывать тему при выборе обоев |
| `setFont <family>` | шрифт интерфейса |

### Бар, лаунчер, виджеты

| команда | что делает |
|---|---|
| `setBarLayer <layer>` | wlr-слой бара: `top` или `overlay` |
| `setUserPrefix <текст>` | текст перед именем пользователя в баре |
| `setLauncherView <view>` | режим apps в лаунчере: `list` или `grid` |
| `setOsdLayout <bool>` | показывать плашку раскладки |
| `layout <код>` | показать плашку раскладки с текстом (например `ru`) |
| `setWidgetsLocked <bool>` | залочить виджеты рабочего стола (не перетаскиваются) |
| `setHotCorners <bool>` | горячие углы вкл/выкл (сверху слева — настройки, справа — уведомления) |
| `clockEnabled <bool>` | виджет часов на столе вкл/выкл |
| `clockFormat <fmt>` | формат часов (токены `Qt.formatDateTime`, `\n` = перенос) |
| `clockFont <family>` | шрифт часов |
| `clockSize <px>` | размер шрифта часов |
| `clockRole <role>` | цвет часов: `text`, `accent`, `muted` |
| `clockPos <x> <y>` | переместить часы (px) |
| `setVisEnabled <bool>` | визуализатор вкл/выкл |
| `setVisMode <mode>` | стиль: `bars`, `dots`, `blocks` |
| `setVisBars <n>` | число столбиков (4..128) |
| `setVisWidth <px>` / `setVisHeight <px>` | ширина виджета / максимальная высота палочки |
| `setVisRole <role>` | цвет визуализатора: `accent`, `text`, `muted` |
| `setVisGravity <n>` | гравитация 5..100 |
| `setVisBounce <n>` | сила подскакивания 10..200 (%) |
| `visPos <x> <y>` | переместить визуализатор |
| `toggleDnd` | mute уведомлений (без тостов, только в список) |

### Разное

| команда | что делает |
|---|---|
| `setBrightness <0..100>` | установить яркость через активный бэкенд (`ddcutil` / `brightnessctl` / `dim`) |
| `setBrightnessBackend <auto\|ddc\|backlight\|dim>` | выбрать бэкенд яркости |
| `brightnessUp` / `brightnessDown` | ±5 % |
| `setAvatar <path>` | аватар (пустая строка — очистить) |
| `setUnread <n>` | выставить счётчик непрочитанных |
| `setBarHover <bool>` | затемнение полосы под баром (для скриптов наведения) |
| `testNote <summary> <body>` | тестовое уведомление |

## settings.json (`~/.config/meow-lazer/settings.json`)

Перезаписывается шеллом при каждом изменении; удалить файл — вернуть дефолты.

| ключ | значение по умолчанию | смысл |
|---|---|---|
| `font` | `Google Sans` | шрифт интерфейса |
| `wallpaper` | `""` (авто: первый `wp*.png` из `~/Pictures/wp`) | путь к обоям |
| `wallpaperDir` | `""` = `~/Pictures` | папка с обоями |
| `wallpaperMotion` / `wallpaperAll` | `true` | параллакс / на все мониторы |
| `wallAnim` | `true` | анимация выезда новых обоев |
| `themeEnabled` | `false` | `false` = палитра DESIGN.md, `true` = палитра от обоев |
| `scheme` / `autoTheme` | `scheme-tonal-spot` / `true` | схема matugen / пересчёт при смене обоев |
| `brightness` / `brightnessBackend` | `100` / `auto` | яркость / бэкенд |
| `avatar`, `userPrefix` | `""` | аватар, префикс имени |
| `clockSeconds`, `showStats` | `true` | секунды в часах бара, строка счётчиков |
| `dnd`, `toastMs` | `false`, `2500` | mute тостов / сколько живёт тост |
| `osdLayout` | `true` | OSD раскладки |
| `launcherView` | `list` | `list` или `grid` |
| `barLayer` | `top` | `top` или `overlay` |
| `widgetsLocked`, `hotCorners` | `false` | лок виджетов / горячие углы |
| `clockEnabled` … `clockY` | выкл | часы на рабочем столе |
| `visEnabled` … `visY` | выкл | визуализатор |
| `cmdLock` … `cmdPoweroff` | `""`, `systemctl suspend`, `""`, `systemctl reboot`, `systemctl poweroff` | команды питания (пусто = встроенное) |
| `kitty`, `gtk3`, `btop`, … | false (kitty/gtk/btop/helix/luciole/hermes/hyprland true) | тумблеры шаблонов matugen, ключ = ключ шаблона из настроек |

## Шаблоны matugen

В `theme/templates/` лежат свои шаблоны (`kitty.conf.in`, `gtk3.css.in`, `gtk4.css.in`,
`btop.theme.in`, `helix.toml.in`, `Palette.js.in`) и `apps/` + `websites/` из
[InioX/matugen-themes](https://github.com/InioX/matugen-themes) (кроме заменяющих шелл):
alacritty, cava, foot, ghostty, neovim, qt6ct, yazi, zathura, tmux, wezterm, zed, vencord css,
spicetify, starship, rmpc, television, telegram, hyprland (lua), aerc, clipse, colors.css,
ghostwriter, heroic, hyprwat, kvantum (kvconfig + svg), micro, niri, opencode, PrismLauncher,
system24, vivaldi, windows terminal, wine, zen, mcfly, steam, zellij, labwc, cosmic (с post-скриптом),
sway, mangowc, **OBS** (`obs.obt` → `~/.config/obs-studio/themes/meow.obt`), **obsidian**
(vault ищется сам → `.obsidian/snippets/meow.css`), **pywalfox** (`~/.cache/wal/colors.json` +
`pywalfox update`), **firefox** (профиль `chrome/colors.css` + css сайтов youtube/github/bitwarden),
а также **Luciole** (`~/.config/luciole/colors.toml`) и скин **Hermes Desktop**
(`~/.hermes/skins/meow.yaml` — включить: `hermes config set display.skin meow`).

Все выходные каталоги создаются до запуска matugen; каждый шаблон включается/выключается в
настройках (theme → matugen templates).

## Заметки

- Рабочие пространства: Hyprland через `scripts/hypr-state.py` (события + hyprctl), переключение
  также через `niri msg` и `swaymsg`; без композитора точки просто подсвечиваются локально.
- Локскрин проверяет пароль через PAM (конфиг `login`); при ошибке поле очищается и появляется подсказка.
- Яркость: `ddcutil` для DDC/CI-мониторов, `brightnessctl` для подсветки ноутбуков, `dim` как
  программный фолбэк.
- GNOME Shell / `swww` не нужны; обои — собственное окно шелла на слое Background.

Лицензия: GPL-2.0.
