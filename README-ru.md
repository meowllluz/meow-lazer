# dots — шелл Meow Linux

Шелл на Quickshell в стилистике **osu!lazer**: тулбар, кнопки, лого, тайминги и кривые
анимаций взяты из исходников `ppy/osu` и `ppy/osu-framework`. Часть
[Meow Linux](https://github.com/meowllluz/meow-linux).

*by AI agent*

## Что внутри

| часть | файл | заметки |
|---|---|---|
| верхний бар | `Bar/Bar.qml` | тулбар osu!lazer 1:1: 40 px, слева настройки (56) + домик (56, открывает лаунчер) + 4 кнопки режимов как кликабельные воркспейсы (по 40, активная `#00FFAA`, полоска 18×3, 500 мс OutElasticQuarter), справа заглушки (новости…дашборд, музыка с полосой громкости, `Guest` + аватар 32, аналоговые+цифровые часы с «в игре», колокольчик с бейджем). Остальное — визуальные заглушки. |
| лаунчер | `Launcher/Launcher.qml` | поле поиска (OsuTextBox 40 px, радиус 5) + список приложений с иконками темы, `↑ ↓ enter esc` |
| тултипы | `Bar/TooltipHost.qml` | тултипы кнопок тулбара: заголовок 22 bold + подпись 16 под кнопкой (смещение 5 px); у воркспейсов просто 1/2/3/4 |
| дровер настроек | `Drawers/SettingsDrawer.qml` | выезжает слева: слайд 600 мс OutQuint + фейд 300 мс OutQuint (SettingsPanel.cs), сайдбар 170 + контент 400, цвета OverlayColourProvider(Purple); контент — заглушка |
| уведомления | `Notifications/NotificationHost.qml`, `Notifications/NotificationCard.qml`, `Drawers/NotificationsDrawer.qml` | `NotificationOverlay.cs`: панель справа (WIDTH 320, 600 мс OutQuint + 300 мс OutQuint фейд), секции с заголовком `NOTIFICATIONS n` + `CLEAR ALL`, карточки по `Notification.cs` (радиус 6 Background3, 40 px плитка иконки, кнопка-галочка 28 px, зелёная полоска непрочитанного, авторазмер 400 мс OutQuint), новые добавляются вниз как в игре, тосты справа сверху (2500 мс / 12000 мс важные, ховер продлевает, драг «резинкой»: вправо — в список, влево — выкинуть), счётчик непрочитанных на бейдже, mark-all-read при закрытии; источник — D-Bus сервер уведомлений |
| OSD громкости | `Osd/Osd.qml`, `Osd/VolumeMeter.qml` | `VolumeOverlay.cs`: слева во весь экран, градиент 300 px; мастер-метр 140 px (`PinkDarker`) + по 100 px `BlueDarker` на каждый pipewire-стрим; кольцо на `QtQuick.Shapes` (без canvas): полоса 0.75–0.78 диаметра, старт снизу по часовой, число 0.16×диаметра, `MAX` на 100%, кнопка Mute под числом, плашки-подписи; ховер выбирает (scale 1.04 OutExpo + свечение), колесо/драг меняют (ускорение ×1.8, макс ×5); показывается при любой смене громкости (в т.ч. клавиши громкости / wpctl), гаснет через 1 с; если запись через quickshell тихо не сработала — фолбэк на `wpctl set-volume` |
| лаунчер | `Launcher/Launcher.qml` | панель 720×520 по центру на затемнении в палитре топбара (`#191919`, поле `#1e1e1e` → `#282828` с рамкой `#00ffaa` при фокусе, ховер — аддитивное высветление, выделение `#00ffaa` жирным кроссфейдом 80 мс); строки 56 px с подложкой 40 px (радиус 6, Gray(40)) и иконкой 28 px, имя 20 px; открывается сверху вниз кривыми настроек (600 мс OutQuint + фейд 300 мс OutQuint), закрывается кликом мимо |
| плеер | `Player/NowPlaying.qml` | NowPlayingOverlay.cs: панель 400×130, фон — обложка, название/автор из MPRIS, shuffle/prev/play/next/меню, жёлтый прогресс (ховер 5→10 px), 500 мс OutQuint фейд + OutElasticHalf зум |
| градиент бара | `Bar/BarGradient.qml` | на ховере панели — затемнение 80 px (×scale) под баром, 2500 мс OutQuint вход / 200 выход, клики проходят насквозь (`mask: Region {}`) |
| треугольники | `Components/TrianglesBackground.qml` | анимированный порт Triangles.cs за вкладками режимов |
| OSD | `Osd/Osd.qml` | пилюля снизу по центру для громкости/выключения звука |
| уведомления | `Notifications/NotificationHost.qml` | карточки справа сверху (NotificationServer) |
| тема | `State/State.qml`, `theme/templates/` | конвейер matugen: обои → `Theme/Palette.js` + темы приложений |
| анимации | `Theme/OsEasing.js`, `Components/OsuAnim.qml` | точные кривые osu, `*.run(value, ms, easing)` как `ScaleTo()` |

## Что нужно

- `quickshell` (extra), `matugen` (extra)
- `Symbols Nerd Font` для иконок
- любой шрифт интерфейса (по умолчанию `Google Sans`, меняется в настройках → «Общее»)
- `Hyprland` опционально: кнопки воркспейсов появляются, когда Hyprland подключён

## Запуск

```sh
qs -p ~/meowlinux/meow-dotfiles/dots/quickshell   # из репозитория
# после `meow dots`:  qs -c dots
```

IPC (бинды, скрипты):

```sh
qs -c dots ipc call dots toggleLauncher
qs -c dots ipc call dots toggleSettings
qs -c dots ipc call dots applyTheme
qs -c dots ipc call dots setFont "Inter"
qs -c dots ipc call dots osd 0.65
```

## Темы (matugen)

Настройки в `~/.config/dots/settings.json`: `font`, `wallpaper`, `source`
(`wallpaper` или `color`), `color`, `mode` (`dark`/`light`), `scheme` и булев флаг на
каждый шаблон. При первом запуске обои ищутся в `~/Pictures/wp/wp*.png`, иначе —
любая картинка из `~/Pictures/wp`.

«Применить» собирает `~/.cache/dots/matugen.toml` из настроек и запускает `matugen`;
рендерятся только включённые шаблоны.

| шаблон | куда пишет | что докрутить руками один раз |
|---|---|---|
| (всегда) `Palette.js.in` | `<shell>/Theme/Palette.js` | — |
| `kitty.conf.in` | `~/.config/kitty/themes/dots.conf` | `include themes/dots.conf` в kitty.conf |
| `gtk3.css.in` | `~/.config/gtk-3.0/dots.css` | `@import url("dots.css");` в gtk.css |
| `gtk4.css.in` | `~/.config/gtk-4.0/dots.css` | `@import url("dots.css");` в gtk.css |
| `btop.theme.in` | `~/.config/btop/themes/dots.theme` | выбрать тему `dots` в настройках btop |
| `helix.toml.in` | `~/.config/helix/themes/dots.toml` | `theme = "dots"` в config.toml helix |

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
