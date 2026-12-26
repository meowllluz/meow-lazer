# dots — шелл Meow Linux

Шелл на Quickshell в стилистике **osu!lazer**: тулбар, кнопки, лого, тайминги и кривые
анимаций взяты из исходников `ppy/osu` и `ppy/osu-framework`. Часть
[Meow Linux](https://github.com/meowllluz/meow-linux).

*by AI agent*

## Что внутри

| часть | файл | заметки |
|---|---|---|
| верхний бар | `Bar/Bar.qml`, `Bar/SystemStats.qml`, `Components/ToolbarButton.qml` | дизайн Meow Linux (`Theme/Meow.js`, из `DESIGN.md`): чернильная полоса `#14110F` с волосяной линией снизу, приглушённые иконки → розовые на ховере/активные. Слева: настройки + домик (лаунчер) + пронумерованные воркспейсы из Hyprland (активный — розовый + подчёркивание 16×2). Справа: строка системных счётчиков (ram | cpu | gpu temp | vram | bat на ноутах), музыка с полосой громкости (скролл = громкость), юзер с плиткой аватара, аналоговые+цифровые часы, колокольчик с бейджем |
| дровер настроек | `Drawers/SettingsDrawer.qml` | выезжает слева: слайд 600 мс OutQuint + фейд 300 мс OutQuint (SettingsPanel.cs), сайдбар 170 + контент 400, цвета OverlayColourProvider(Purple); контент — заглушка |
| уведомления | `Notifications/NotificationHost.qml`, `NotificationCard.qml` | тост-трей справа сверху: 2500 мс / 12000 мс важные, ховер пауза, драг резинкой (вправо — в список, влево — выкинуть), клик — закрыть; записи с постоянными id, поэтому закрытие/перенос реально убирают нужную карточку |
| control center | `Drawers/ControlCenter.qml` | футер панели уведомлений, 4 плитки (2×2, поверхность + волосяная рамка, на ховере акцентная рамка + свечение): **power** (лок / выкл / сон / ребут), **power mode** (циклит профили power-profiles-daemon), **network** (wi-fi вкл + список сетей через nmcli, ввод пароля, bluetooth вкл + спаренные устройства через bluetoothctl), **quick** (глиф из `settings.json` → `quickGlyph`, подпрыгивает по клику) |
| OSD громкости | `Osd/Osd.qml`, `Osd/VolumeMeter.qml` | слева градиент цвета фона на всю высоту; мастер 140 (подпись `master`, розовый акцент) + по 100 px на каждое приложение со звуком (`media.class == Stream/Output/Audio`, тёплый бумажный цвет) — трекаются все ноды pipewire, чтобы свойства загрузились; кольцо на `QtQuick.Shapes` (старт снизу, по часовой, 270° на 100%), `MAX` при ≥99.5%, волосяная кнопка mute; ховер/выбор = scale 1.04 + размытое свечение (розовое у мастера, бумажное у приложений); колесо/драг меняют (ускорение ×1.8, макс ×5); показывается на любую смену громкости (клавиши громкости / wpctl), гаснет через 1 с; фолбэк на `wpctl` если запись через quickshell тихо не прошла |
| лаунчер | `Launcher/Launcher.qml` | компактный нижний лайн-арт ящик (620), два режима на Tab: **apps** (строки на волосяных плашках, выбранная — акцентная рамка, нижняя строка `> search` с подчёркиванием) и **wallpapers** (превью, ← → стрелки/кнопки, Enter применяет; все мониторы или этот экран) |
| плеер | `Player/NowPlaying.qml` | NowPlayingOverlay.cs: панель 400×130, фон — обложка, название/автор из MPRIS, shuffle/prev/play/next/меню, жёлтый прогресс (ховер 5→10 px), 500 мс OutQuint фейд + OutElasticHalf зум |
| градиент бара | `Bar/BarGradient.qml` | на ховере панели — затемнение 80 px (×scale) под баром, 2500 мс OutQuint вход / 200 выход, клики проходят насквозь (`mask: Region {}`) |
| треугольники | `Components/TrianglesBackground.qml` | анимированный порт Triangles.cs за вкладками режимов |
| OSD | `Osd/Osd.qml` | пилюля снизу по центру для громкости/выключения звука |
| уведомления | `Notifications/NotificationHost.qml`, `NotificationCard.qml` | тост-трей справа сверху: 2500 мс / 12000 мс важные, ховер пауза, драг резинкой (вправо — в список, влево — выкинуть), клик — закрыть; записи с постоянными id, поэтому закрытие/перенос реально убирают нужную карточку |
| control center | `Drawers/ControlCenter.qml` | футер панели уведомлений, 4 плитки (2×2, поверхность + волосяная рамка, на ховере акцентная рамка + свечение): **power** (лок / выкл / сон / ребут), **power mode** (циклит профили power-profiles-daemon), **network** (wi-fi вкл + список сетей через nmcli, ввод пароля, bluetooth вкл + спаренные устройства через bluetoothctl), **quick** (глиф из `settings.json` → `quickGlyph`, подпрыгивает по клику) |
| тема | `State/State.qml`, `theme/templates/` | конвейер matugen: обои → `Theme/Palette.js` + темы приложений |
| анимации | `Theme/OsEasing.js`, `Components/OsuAnim.qml` | точные кривые osu, `*.run(value, ms, easing)` как `ScaleTo()` |
| обои | `Wallpaper/Wallpaper.qml`, `scripts/hypr-cursor.py` | background-окно на каждый монитор: картинка обоев, математика osu `ParallaxContainer` (amount 0.02, scale 1.02, насыщение `1 - 0.999^|rel|`, сглаживание 100 мс), при открытии уведомлений/настроек уезжают в сторону (500 мс); позиция курсора читается из командного сокета Hyprland одним процессом-хелпером |
| настройки | `Drawers/SettingsDrawer.qml`, `Components/FilePicker.qml` | узкая панель слева (500) со сворачиваемыми анимированными группами: appearance (сетка обоев + выбор папки, аватар через файл-пикер, параллакс/все мониторы, яркость + бэкенд), system (встроенный control center), shell (секунды часов, системная строка, OSD раскладки, время тоста, глиф quick, часы на рабочем столе), theme (чипы схемы палитры, авто-тема, 25 шаблонов matugen с тумблерами, apply) |
| яркость | `SunDim.qml`, `Osd/BrightnessMeter.qml` | бэкенды: `ddcutil` (внешние мониторы, DDC/CI), `brightnessctl` (подсветка ноутов), `dim` (программное затемнение); авто-детект или выбор в настройках; значение применяется через 180 мс после последнего изменения; кольцевой OSD; IPC `brightnessUp` / `brightnessDown` |
| палитра | `Theme/MeowColors.qml` | живая палитра шелла: парсит `Theme/Palette.js` от matugen и мапит роли (фон=surface, карточки=surfaceContainerLow/High, рамки=outlineVariant, текст=onSurface, акцент=primary); все цвета в шелле привязаны к ней, смена обоев сразу перекрашивает всё; фолбэк — токены из DESIGN.md |
| часы на рабочем столе | `Wallpaper/DesktopClock.qml` | текстовый виджет на обоях (слой Bottom, input-маска только на область часов): свой формат даты (Qt, `\n` = перенос), шрифт, роль цвета из палитры, размер, позиция слайдерами или мышкой |
| OSD | `Osd/Osd.qml`, `Osd/VolumeMeter.qml`, `Osd/BrightnessMeter.qml` | громкость (мастер + приложения), яркость (кольцо), раскладка (us/ru по событию `activelayout` из Hyprland через `scripts/hypr-events.py`) |
| токены дизайна | `Theme/Meow.js` | палитра из `DESIGN.md` (bg/surface/surface-2/border/text/muted/accent/accent-fill), Google Sans + Google Sans Code, радиусы 28/16/12/8, cubic-bezier кривые (std/emph/spring/in) |

## Что нужно

- `quickshell` (extra), `matugen` (extra)
- `Symbols Nerd Font` для иконок, шрифты `Google Sans` + `Google Sans Code` (типографика сайта)
- `power-profiles-daemon` (плитка режима питания), `networkmanager` (`nmcli`), `bluez` (`bluetoothctl`)
- `python3` (счётчики в баре, хелперы курсора/событий Hyprland), `brightnessctl` / `ddcutil` (яркость)
- `Hyprland` опционально: кнопки воркспейсов появляются, когда Hyprland подключён

## Запуск

```sh
qs -p ~/meowlinux/meow-dotfiles/meow-lazer/quickshell   # из репозитория
# после `meow dots`:  qs -c meow-lazer
```

IPC (бинды, скрипты):

```sh
qs -c meow-lazer ipc call meow-lazer toggleLauncher
qs -c meow-lazer ipc call meow-lazer toggleSettings
qs -c meow-lazer ipc call meow-lazer applyTheme
qs -c meow-lazer ipc call meow-lazer setFont "Inter"
qs -c meow-lazer ipc call meow-lazer osd 0.65
```

## Темы (matugen)

Настройки в `~/.config/meow-lazer/settings.json`: `font`, `wallpaper`, `source`
(`wallpaper` или `color`), `color`, `mode` (`dark`/`light`), `scheme` и булев флаг на
каждый шаблон. При первом запуске обои ищутся в `~/Pictures/wp/wp*.png`, иначе —
любая картинка из `~/Pictures/wp`.

«Применить» собирает `~/.cache/meow-lazer/matugen.toml` из настроек и запускает `matugen`;
рендерятся только включённые шаблоны.

| шаблон | куда пишет | что докрутить руками один раз |
|---|---|---|
| (всегда) `Palette.js.in` | `<shell>/Theme/Palette.js` | — |
| `kitty.conf.in` | `~/.config/kitty/themes/meow.conf` | `include themes/meow.conf` в kitty.conf |
| `gtk3.css.in` | `~/.config/gtk-3.0/meow.css` | `@import url("meow.css");` в gtk.css |
| `gtk4.css.in` | `~/.config/gtk-4.0/meow.css` | `@import url("meow.css");` в gtk.css |
| `btop.theme.in` | `~/.config/btop/themes/meow.theme` | выбрать тему `dots` в настройках btop |
| `helix.toml.in` | `~/.config/helix/themes/meow.toml` | `theme = "dots"` в config.toml helix |

Шаблоны `gtk3/gtk4/btop/helix` адаптированы из Noctalia (MIT). `base16` от matugen для
картинок сломан (акценты сваливаются в цвет фона), поэтому терминальная палитра
считается из ролей M3 в `Palette.js` (`term[]`).

## Константы стиля (из исходников osu!lazer)

- `Toolbar.HEIGHT = 40`, кнопка тулбара 40×40, иконка 20, `CornerRadius` 5 (кнопки/поля), 6 (тулбар), 10 (карточки)
- hover: вход 300 мс OutQuint / выход 200 мс Out; вспышка клика 50→800 мс (ToolbarButton)
- `OsuButton`: hover 0.2→0.1 (40→800 мс), нажатие scale 0.9 за 4000 мс OutQuint, отпуск 1 за 1000 мс OutElastic
- `OsuLogo`: пульс на бит −2 % за 60 мс, возврат за `beatLength·2` OutQuint; hover 1.1 OutElastic 500 мс
- easing: `Theme/OsEasing.js` (формулы из `osu.Framework/Graphics/Transforms/DefaultEasingFunction.cs`)
- при открытом блокирующем оверлее экран под ним темнеет: `ScreenContainer.FadeColour(OsuColour.Gray(0.5f), 500, OutQuint)` (`osu.Game/OsuGame.cs`) — в QML чёрный rect 50% alpha с тем же таймингом
- кнопки-оверлеи тулбара становятся Carmine (`#ff0542` opacity 180, additive), пока их оверлей открыт — 200 мс OutQuint (ToolbarOverlayToggleButton.cs); в QML это `#cd1d48`
- бар разложен в 40 px пространстве osu! и масштабируется `T.uiScale = 1.475` (тулбар 40 px — это 59 px на 2560×1440)
- воркспейсы: в Hyprland 0.56+ диспетчеры — это Lua (`hl.dsp.focus({ workspace = N })`), старый `workspace N` не работает; колесо мыши над вкладками гоняет `e+1`/`e-1`
- часы фиксированной ширины (в игре `With(fixedWidth: true)`): в QML ширина по `88:88:88`, текст по центру — тиканье не двигает бар
- громкость в баре: `Pipewire.defaultAudioSink.audio.volume` работает только при `PwObjectTracker { objects: [Pipewire.defaultAudioSink] }`
- скролл в любом месте иконки ноты в баре меняет общую громкость и показывает OSD (ToolbarMusicButton.OnScroll: фокус на мастер + полоса громкости 3→6 px на 1 с, 500 мс OutQuint); ховер-градиент бара через `HoverHandler`, чтобы кнопки не перехватывали ховер
- прогресс плеера интерполируется локально (таймер 200 мс) и пересинхронизируется по `positionChanged`
- цвета бара: `Theme/OsColors.js` (`#191919` Gray(0.1), селектор `#1e1e1e` + треугольники, hover `Gray(80).Opacity(180)` additive ≈ белый 0.245, flash ≈ белый 0.435)
- иконочный шрифт osu! проприетарный (osu-resources, CC BY-NC, bitmap); иконки тулбара — ближайшие глифы Symbols Nerd Font (MDI outline), 4 иконки режимов перерисованы в `Components/RulesetIcon.qml`
- роли палитры: `osu.Game/Graphics/OsuColour.cs` (брендовые цвета osu! всегда фиксированы: `osuPink #ff66ab`, `osuYellow #ffcc22`, …)

## Лицензия

GPL-2.0 (`LICENSE`).

## Добавления meow-lazer

- **трей**: `Bar/Tray.qml` — иконки StatusNotifierItem в баре (ЛКМ — activate, ПКМ / только-меню — DBus-меню, колесо — scroll).
- **плитка mute**: 4-я плитка центра уведомлений — DND: уведомления не всплывают тостами, а сразу ложатся в список (`settings.dnd`).
- **лаунчер**: `list` или `icon grid` (настройки → shell → launcher); режим обоев держит список приложений сверху и прямоугольное превью ниже со скользящей сменой; смена обоев на столе — новая картинка заезжает поверх старой со случайной стороны (настройки → appearance → wallpaper motion → switch animation).
- **виджеты рабочего стола**: часы и новый **аудиовизуализатор** (cava, `Wallpaper/DesktopVisualizer.qml` + `scripts/cava-bridge.py`): стили bars / dots / blocks, число столбиков, ширина, высота палочек, цвет, X/Y; оба можно залочить от перетаскивания (`settings.widgetsLocked`).
- **горячие углы**: `Bar/HotCorner.qml` — 7px поверхности в верхних углах (настройки / уведомления), без привязки к композитору, по умолчанию выкл.
- **меню пользователя**: `Bar/UserMenu.qml` — клик по виджету имени (префикс настраивается) → lock session / log out.
- **компактный OSD раскладки**: `Osd/LayoutOsd.qml` — маленькая плашка сверху по центру под баром.
- **волнистый прогресс** в плеере (material), canvas-синусоида.
- **состояние сессии**: `scripts/hypr-state.py` отдаёт рабочие пространства / фуллскрин / раскладку; переключение поддерживает `niri msg` и `swaymsg`; параллакс обоев встаёт при фуллскрин окне.
- **слой бара**: `top` или `overlay` (настройки → shell → bar).
- **matugen тема вкл/выкл**: выкл (по умолчанию) = токены DESIGN.md, вкл = палитра от обоев.
- **настройки**: заголовки разделов с линиями, во всех разделах линейные блоки, при открытии — первая страница; в system: кнопки питания, чипы режима питания и полноценные менеджеры wi-fi / bluetooth (`Components/NetSettings.qml`, кнопки rescan в шапке списков).
- **шаблоны**: все из matugen-themes кроме заменяющих шелл — включая pywalfox (~/.cache/wal/colors.json + post hook `pywalfox update`), firefox `chrome/colors.css` + css сайтов (youtube/github/bitwarden), aerc, clipse, ghostwriter, heroic, hyprwat, kvantum, micro, niri, opencode, PrismLauncher, discord system24, vivaldi, windows terminal, wine, zen, + прежние.
- **переименование**: шелл — `meow-lazer` (имя на сайте и в readme: meow!Lazer); конфиг `~/.config/meow-lazer`, IPC `ipc call meow-lazer …`, темы `meow.*`, скин Hermes `~/.hermes/skins/meow.yaml` (`hermes config set display.skin meow`).
