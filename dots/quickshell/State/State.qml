import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../Theme"

// Global state of the shell (instantiated once in shell.qml and passed to every
// window as `st`). Also owns settings.json and the matugen theme pipeline.
QtObject {
    id: st

    // ---- transient UI -------------------------------------------------------
    property bool launcherOpen: false
    property string launcherQuery: ""
    property bool settingsOpen: false
    property bool notificationsOpen: false
    property bool playerOpen: false
    property bool barHovered: false
    readonly property string userName: Quickshell.env("USER") || "Guest"
    property var tooltip: null
    function showTooltip(main, sub, x, right) { tooltip = { main: main, sub: sub, x: x, right: right } }
    function hideTooltip() { tooltip = null }
    // ---- OSD (volume + brightness) ----
    property bool osdVisible: false
    property int osdPingN: 0            // bumped on every change -> restarts the 1s hide timer
    property string osdSelected: "master"
    property string osdKind: "volume"   // "volume" | "brightness" | "layout"
    function showBrightnessOsd() {
        osdKind = "brightness"
        osdVisible = true
        osdPingN++
    }
    // true while a text field inside a layer-shell panel (wifi password etc) holds focus, so the
    // panel windows can grab the keyboard (WlrKeyboardFocus.Exclusive) instead of passing keys
    // through to the focused app window
    property bool textFocus: false
    // ---- keyboard layout OSD (Hyprland activelayout events) ----
    property string layoutLabel: ""
    function layoutCode(name) {
        var s = String(name || "").trim().toLowerCase()
        if (s === "") return ""
        if (s.indexOf("english") === 0 || s.indexOf("us") === 0) return "us"
        if (s.indexOf("russian") === 0 || s.indexOf("ru") === 0) return "ru"
        if (s.indexOf("ukrainian") === 0 || s.indexOf("ua") === 0) return "ua"
        if (s.indexOf("german") === 0 || s.indexOf("de") === 0) return "de"
        var w = s.replace(/[^a-z\u0400-\u04ff ]/g, "").split(" ")[0]
        return w.slice(0, 2)
    }
    function showLayoutOsd(label) {
        layoutLabel = label
        if (!osdLayout) return
        osdKind = "layout"
        osdVisible = true
        osdPingN++
    }
    property Process hyprEvents: Process {
        command: ["python3", "-u", st.shellDir + "/scripts/hypr-events.py"]
        running: st.hyprSig !== ""
        stdout: SplitParser {
            onRead: function (line) {
                if (line.indexOf("activelayout>>") !== 0) return
                var body = line.slice("activelayout>>".length)
                var i = body.indexOf(",")
                var name = i >= 0 ? body.slice(i + 1) : body
                var code = st.layoutCode(name)
                if (code !== "" && code !== st.layoutLabel) st.showLayoutOsd(code)
            }
        }
    }
    property real volAccelModifier: 1
    property Timer volAccelReset: Timer { interval: 150; onTriggered: st.volAccelModifier = 1 }

    // ---- notifications (list + toast tray) -- entries carry a stable id: Repeater gives the
    // delegates copies of the JS objects, so everything here compares by id, never by reference ----
    property var notes: []     // permanent list: { id, n, summary, body, appName, read, important }
    property var toasts: []    // toast tray: same entries
    property int unread: 0
    property int seq: 0
    property var seen: ({})

    // first time a card is built for this entry -> play the load animation once
    function isFresh(e) {
        if (!e || e.id === undefined) return false
        if (seen[e.id]) return false
        seen[e.id] = true
        return true
    }
    function findById(list, id) {
        for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i]
        return null
    }
    function recount() {
        var c = toasts.length
        for (var i = 0; i < notes.length; i++) if (!notes[i].read) c++
        unread = c
    }
    function addNote(n) {
        n.tracked = true
        var e = { id: ++st.seq, n: n, summary: n.summary || "", body: n.body || "", appName: n.appName || "", read: false, important: n.urgency === 2 }
        if (notificationsOpen) notes = notes.concat([e])
        else toasts = toasts.concat([e])
        recount()
    }
    function flushToasts() {          // opening the panel moves every toast into the permanent list
        if (toasts.length === 0) return
        notes = notes.concat(toasts)
        toasts = []
        recount()
    }
    function forwardToast(e) {        // toast timed out / dragged right -> permanent store
        var orig = findById(toasts, e.id)
        if (!orig) return
        toasts = toasts.filter(function (x) { return x.id !== e.id })
        notes = notes.concat([orig])
        recount()
    }
    function markAllRead() {
        for (var i = 0; i < notes.length; i++) notes[i].read = true
        notes = notes.slice()
        toasts = []
        recount()
    }
    function dropNote(e) {
        notes = notes.filter(function (x) { return x.id !== e.id })
        toasts = toasts.filter(function (x) { return x.id !== e.id })
        recount()
    }
    function dismissNote(e) {
        var orig = findById(notes, e.id) || findById(toasts, e.id)
        dropNote(e)
        if (orig && orig.n) { try { orig.n.dismiss() } catch (err) {} }
    }
    function clearAllNotes() {
        var copy = notes
        notes = []
        for (var i = 0; i < copy.length; i++) if (copy[i].n) { try { copy[i].n.dismiss() } catch (err) {} }
        recount()
    }

    // ---- control center (the drawer footer) ---------------------------------
    property string ccPanel: ""       // "" | "power" | "net"
    function toggleCcPanel(name) { ccPanel = ccPanel === name ? "" : name }

    // ---- volume adjustment (VolumeMeter.adjust / ToolbarMusicButton.OnScroll) --
    //   delta *= accelerationModifier (x1.8 per scroll, max 5, resets after 150 ms)
    //   Volume += sign(delta) * max(precision 0.01, |delta * adjust_step 0.01|)
    // VolumeOverlay.Show(): when hidden -> FocusMasterVolume()
    function showVolumeOsd() {
        // a layout OSD showing right now must not be stomped by stray pipewire volume events
        if (osdVisible && osdKind === "layout") return
        if (!osdVisible || osdKind !== "volume") osdSelected = "master"
        osdKind = "volume"
        osdVisible = true
        osdPingN++
    }
    function adjustNodeVolume(node, notches) {
        if (!node || !node.audio || notches === 0) return
        volAccelReset.restart()
        var delta = notches * volAccelModifier
        volAccelModifier = Math.min(5, volAccelModifier * 1.8)
        var cur = node.audio.volume
        var step = Math.max(0.01, Math.abs(delta * 0.01))
        var next = Math.max(0, Math.min(1, cur + (delta > 0 ? step : -step)))
        node.audio.volume = next
        // PwNodeBoundAudio::setVolumes is a silent no-op when the node's volume props were never
        // loaded (device-backed sinks), so confirm the write and fall back to wpctl if it didn't land.
        volChecks = volChecks.concat([{ node: node, prev: cur, target: next }])
        volCheckTimer.restart()
    }
    property var volChecks: []
    property Timer volCheckTimer: Timer {
        interval: 180
        onTriggered: {
            var list = st.volChecks
            st.volChecks = []
            for (var i = 0; i < list.length; i++) {
                var c = list[i]
                var now = c.node && c.node.audio ? c.node.audio.volume : c.prev
                if (Math.abs(now - c.prev) < 0.0005 && Math.abs(c.target - c.prev) > 0.0005) {
                    var delta = c.target - c.prev
                    var id = (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.id === c.node.id)
                        ? "@DEFAULT_AUDIO_SINK@" : ("" + c.node.id)
                    var pct = Math.max(1, Math.round(Math.abs(delta) * 100))
                    Quickshell.execDetached(["wpctl", "set-volume", id, pct + "%" + (delta > 0 ? "+" : "-")])
                }
            }
        }
    }
    // ToolbarMusicButton.focusForAdjustment(): FocusMasterVolume() + expandVolumeBarTemporarily()
    function adjustMasterVolume(notches) {
        var sink = Pipewire.defaultAudioSink
        if (!sink || !sink.audio) return
        adjustNodeVolume(sink, notches)
        showVolumeOsd()
    }
    // the default sink is always tracked so its volume/muted props are available to write as well
    property PwObjectTracker sinkTracker: PwObjectTracker {
        objects: { var a = []; if (Pipewire.defaultAudioSink) a.push(Pipewire.defaultAudioSink); return a }
    }
    // the OSD also appears when the volume is changed from outside (volume keys, wpctl, other apps)
    property Connections sinkAudio: Connections {
        target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
        function onVolumeChanged() { st.showVolumeOsd() }
        function onMutedChanged() { st.showVolumeOsd() }
    }

    // ---- wallpaper (one per monitor when wallpaperAll is off) --------------------------------
    property var wallpapers: []
    function refreshWallpapers() { wallProc.running = true }
    function wallpaperFor(name) {
        if (!settingsAdapter.wallpaperAll) {
            try {
                var m = JSON.parse(settingsAdapter.wallpaperByOutput || "{}")
                if (m && name && m[name]) return m[name]
            } catch (e) {}
        }
        return settingsAdapter.wallpaper || ""
    }
    function applyWallpaper(path, all, screenName) {
        var every = all === undefined ? settingsAdapter.wallpaperAll : all
        if (every) {
            settingsAdapter.wallpaper = path
        } else if (screenName) {
            try {
                var m = JSON.parse(settingsAdapter.wallpaperByOutput || "{}")
                m[screenName] = path
                settingsAdapter.wallpaperByOutput = JSON.stringify(m)
            } catch (e) { settingsAdapter.wallpaper = path }
        } else settingsAdapter.wallpaper = path
        save()
        if (settingsAdapter.autoTheme) applyTheme()
    }
    function setAvatar(path) { settingsAdapter.avatar = path; save() }
    function setClockSeconds(v) { settingsAdapter.clockSeconds = v; save() }
    function setShowStats(v) { settingsAdapter.showStats = v; save() }
    function setToastMs(v) { settingsAdapter.toastMs = Math.max(500, Math.min(15000, Math.round(v))); save() }
    function setQuickGlyph(g) { settingsAdapter.quickGlyph = g; save() }
    function setWallpaperMotion(v) { settingsAdapter.wallpaperMotion = v; save() }
    function setWallpaperAll(v) { settingsAdapter.wallpaperAll = v; save() }
    // ---- brightness: ddcutil (external monitors), brightnessctl (backlight), or a dim veil ----
    property string detectedBackend: ""
    readonly property string effectiveBrightnessBackend:
        brightnessBackend === "auto" ? (detectedBackend !== "" ? detectedBackend : "dim") : brightnessBackend
    property int pendingBrightness: -1
    property Timer brightApply: Timer {
        interval: 180
        onTriggered: {
            if (st.pendingBrightness < 0) return
            var b = st.pendingBrightness
            st.pendingBrightness = -1
            if (st.effectiveBrightnessBackend === "ddc")
                Quickshell.execDetached(["ddcutil", "setvcp", "10", "" + b])
            else if (st.effectiveBrightnessBackend === "backlight")
                Quickshell.execDetached(["brightnessctl", "set", b + "%"])
        }
    }
    property Process brightDetect: Process {
        command: ["sh", "-c", "if brightnessctl -l 2>/dev/null | grep -q \"class 'backlight'\"; then echo backlight; elif ddcutil detect --brief 2>/dev/null | grep -q '^Display'; then echo ddc; else echo dim; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                var b = text.trim()
                if (b !== "") st.detectedBackend = b
                if (b === "ddc") st.brightRead.running = true
                else if (b === "backlight") st.brightReadBL.running = true
            }
        }
    }
    property Process brightRead: Process {
        command: ["ddcutil", "getvcp", "10", "--terse"]
        stdout: StdioCollector {
            onStreamFinished: {
                // "VCP 10 C 100 100"
                var f = text.trim().split(/\s+/)
                if (f.length >= 5) {
                    var v = parseInt(f[3])
                    if (!isNaN(v) && v > 0) settingsAdapter.brightness = v
                }
            }
        }
    }
    property Process brightReadBL: Process {
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | head -1 | cut -d, -f4"]
        stdout: StdioCollector {
            onStreamFinished: {
                var v = parseInt(text.trim().replace("%", ""))
                if (!isNaN(v)) settingsAdapter.brightness = v
            }
        }
    }
    function setBrightness(v) {
        var b = Math.max(5, Math.min(100, Math.round(v)))
        settingsAdapter.brightness = b
        save()
        if (effectiveBrightnessBackend !== "dim") {
            pendingBrightness = b
            brightApply.restart()
        }
        showBrightnessOsd()
    }
    function setBrightnessBackend(b) {
        settingsAdapter.brightnessBackend = b
        save()
        if (b !== "auto") {
            if (b === "ddc") brightRead.running = true
            else if (b === "backlight") brightReadBL.running = true
        }
    }
    Component.onCompleted: { refreshWallpapers(); brightDetect.running = true }
    property Process wallProc: Process {
        command: ["sh", "-c", "find \"$WALL_DIR\" /usr/share/backgrounds -maxdepth 4 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) 2>/dev/null | sort"]
        environment: ({ "WALL_DIR": st.wallpaperDirPath })
        stdout: StdioCollector {
            onStreamFinished: {
                var ls = text.split("\n")
                var out = []
                for (var i = 0; i < ls.length; i++) if (ls[i].trim() !== "") out.push(ls[i].trim())
                st.wallpapers = out
            }
        }
    }

    // ---- cursor position (Hyprland socket, scripts/hypr-cursor.py) for the wallpaper parallax --
    readonly property string hyprSig: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || ""
    property real cursorX: 0
    property real cursorY: 0
    property Process cursorProc: Process {
        command: ["python3", "-u", st.shellDir + "/scripts/hypr-cursor.py"]
        running: st.wallpaperMotion === true && st.hyprSig !== ""
        stdout: SplitParser {
            onRead: function (line) {
                var f = line.trim().split(/\s+/)
                if (f.length >= 2) {
                    st.cursorX = parseFloat(f[0])
                    st.cursorY = parseFloat(f[1])
                }
            }
        }
    }

    // ---- system counters for the bar (scripts/sysinfo.py, one line per second) --------------
    property int ramPct: 0
    property real ramTotal: 0
    property real ramUsed: 0
    property int cpuPct: 0
    property int gpuTemp: 0
    property int vramUsed: 0
    property int vramTotal: 0
    property int batPct: 0
    property string batStatus: "-"
    property Process sysInfo: Process {
        command: ["python3", "-u", st.shellDir + "/scripts/sysinfo.py"]
        running: true
        stdout: SplitParser {
            onRead: function (line) {
                var f = line.trim().split(/\s+/)
                if (f.length < 9) return
                st.ramPct = parseInt(f[0])
                st.ramTotal = parseFloat(f[1])
                st.ramUsed = parseFloat(f[2])
                st.cpuPct = parseInt(f[3])
                st.gpuTemp = parseInt(f[4])
                st.vramUsed = parseInt(f[5])
                st.vramTotal = parseInt(f[6])
                st.batPct = parseInt(f[7])
                st.batStatus = f[8]
            }
        }
    }

    // ---- paths --------------------------------------------------------------
    readonly property string home: Quickshell.env("HOME")
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")) + "/dots"
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")) + "/dots"
    readonly property string shellDir: Quickshell.shellDir
    readonly property string templatesDir: shellDir + "/theme/templates"

    // the JsonAdapter instance itself, for the settings UI
    readonly property QtObject cfg: settingsAdapter

    // ---- settings (reactive, backed by JsonAdapter below) --------------------
    readonly property string font: settingsAdapter.font
    readonly property string wallpaper: settingsAdapter.wallpaper
    readonly property string source: settingsAdapter.source
    readonly property string color: settingsAdapter.color
    readonly property string mode: settingsAdapter.mode
    readonly property string scheme: settingsAdapter.scheme
    readonly property bool autoTheme: settingsAdapter.autoTheme
    readonly property var schemes: [
        { k: "scheme-tonal-spot", t: "tonal spot" },
        { k: "scheme-content", t: "content" },
        { k: "scheme-expressive", t: "expressive" },
        { k: "scheme-fidelity", t: "fidelity" },
        { k: "scheme-vibrant", t: "vibrant" },
        { k: "scheme-monochrome", t: "monochrome" },
        { k: "scheme-neutral", t: "neutral" },
        { k: "scheme-rainbow", t: "rainbow" },
        { k: "scheme-fruit-salad", t: "fruit salad" },
        { k: "scheme-smart", t: "smart" }
    ]
    // control center quick tile: any Nerd Font glyph, changeable in settings
    readonly property string quickGlyph: settingsAdapter.quickGlyph
    readonly property bool wallpaperMotion: settingsAdapter.wallpaperMotion
    readonly property bool wallpaperAll: settingsAdapter.wallpaperAll
    readonly property string avatar: settingsAdapter.avatar
    readonly property bool clockSeconds: settingsAdapter.clockSeconds
    readonly property bool showStats: settingsAdapter.showStats
    readonly property int toastMs: settingsAdapter.toastMs
    readonly property int brightness: settingsAdapter.brightness
    readonly property bool osdLayout: settingsAdapter.osdLayout
    readonly property string brightnessBackend: settingsAdapter.brightnessBackend
    readonly property string wallpaperDir: settingsAdapter.wallpaperDir
    readonly property string wallpaperDirPath: {
        var d = settingsAdapter.wallpaperDir
        if (d === "") d = st.home + "/Pictures"
        if (d.indexOf("~/") === 0) d = st.home + d.slice(1)
        return d
    }
    // ---- desktop clock widget ----
    readonly property bool clockEnabled: settingsAdapter.clockEnabled
    readonly property string clockFormat: settingsAdapter.clockFormat
    readonly property string clockFont: settingsAdapter.clockFont
    readonly property int clockSize: settingsAdapter.clockSize
    readonly property string clockRole: settingsAdapter.clockRole
    readonly property real clockX: settingsAdapter.clockX
    readonly property real clockY: settingsAdapter.clockY
    function setClockEnabled(v) { settingsAdapter.clockEnabled = v; save() }
    function setClockFormat(f) { settingsAdapter.clockFormat = f; save() }
    function setClockFont(f) { settingsAdapter.clockFont = f; save() }
    function setClockSize(s) { settingsAdapter.clockSize = Math.max(12, Math.min(260, Math.round(s))); save() }
    function setClockRole(r) { settingsAdapter.clockRole = r; save() }
    function moveClock(x, y) {
        settingsAdapter.clockX = Math.max(0, Math.round(x))
        settingsAdapter.clockY = Math.max(0, Math.round(y))
    }
    readonly property string wallpaperDirLabel: {
        var p = st.wallpaperDirPath
        return p.indexOf(st.home) === 0 ? "~" + p.slice(st.home.length) : p
    }
    function setWallpaperDir(p) {
        settingsAdapter.wallpaperDir = p
        save()
        refreshWallpapers()
    }
    function setOsdLayout(v) { settingsAdapter.osdLayout = v; save() }

    property bool themesDirty: false
    property bool themeRunning: false
    property string themeError: ""
    readonly property string themeStatus: themeError !== "" ? themeError
        : (themeRunning ? "applying…" : (themesDirty ? "not applied" : "up to date"))

    function save() { settingsFile.writeAdapter() }
    function setFont(f) { settingsAdapter.font = f; save() }
    function setWallpaper(w) { settingsAdapter.wallpaper = w; save() }
    function setMode(m) { settingsAdapter.mode = m; save() }
    function setScheme(s) { settingsAdapter.scheme = s; save(); if (settingsAdapter.autoTheme) applyTheme() }
    function setAutoTheme(v) { settingsAdapter.autoTheme = v; save() }
    function toggleTemplate(name) {
        cfg[name] = !cfg[name]
        themesDirty = true
        save()
    }

    // Only enabled templates are written into the generated matugen config.
    readonly property var templateList: [
        { key: "kitty", label: "kitty", out: ".config/kitty/themes/dots.conf", tmpl: "kitty.conf.in" },
        { key: "gtk3", label: "GTK 3", out: ".config/gtk-3.0/dots.css", tmpl: "gtk3.css.in" },
        { key: "gtk4", label: "GTK 4", out: ".config/gtk-4.0/dots.css", tmpl: "gtk4.css.in" },
        { key: "btop", label: "btop", out: ".config/btop/themes/dots.theme", tmpl: "btop.theme.in" },
        { key: "helix", label: "helix", out: ".config/helix/themes/dots.toml", tmpl: "helix.toml.in" },
        { key: "alacritty", label: "alacritty", out: ".config/alacritty/themes/dots.toml", tmpl: "apps/alacritty.toml" },
        { key: "cava", label: "cava", out: ".config/cava/themes/dots", tmpl: "apps/cava.ini" },
        { key: "foot", label: "foot", out: ".config/foot/themes/dots", tmpl: "apps/foot.ini" },
        { key: "ghostty", label: "ghostty", out: ".config/ghostty/themes/dots", tmpl: "apps/ghostty" },
        { key: "nvim", label: "neovim", out: ".config/nvim/colors/dots.vim", tmpl: "apps/nvim.vim" },
        { key: "qt6ct", label: "Qt 6ct", out: ".config/qt6ct/colors/dots.conf", tmpl: "apps/qt6ct.conf" },
        { key: "yazi", label: "yazi", out: ".config/yazi/theme.toml", tmpl: "apps/yazi.toml" },
        { key: "zathura", label: "zathura", out: ".config/zathura/dots-colors", tmpl: "apps/zathura" },
        { key: "tmux", label: "tmux", out: ".config/tmux/dots.conf", tmpl: "apps/tmux.conf" },
        { key: "wezterm", label: "wezterm", out: ".config/wezterm/dots.toml", tmpl: "apps/wezterm.toml" },
        { key: "zed", label: "zed", out: ".config/zed/themes/dots.json", tmpl: "apps/zed.json" },
        { key: "vencord", label: "vencord css", out: ".config/Vencord/themes/dots.css", tmpl: "apps/vencord.css" },
        { key: "spicetify", label: "spicetify", out: ".config/spicetify/Themes/dots/color.ini", tmpl: "apps/spicetify.ini" },
        { key: "starship", label: "starship", out: ".config/starship-dots.toml", tmpl: "apps/starship.toml" },
        { key: "rmpc", label: "rmpc", out: ".config/rmpc/themes/dots.ron", tmpl: "apps/rmpc.ron" },
        { key: "television", label: "television", out: ".config/television/themes/dots.toml", tmpl: "apps/television.toml" },
        { key: "telegram", label: "telegram (import)", out: ".config/dots/telegram-dots.tdesktop-theme", tmpl: "apps/telegram.tdesktop-theme" },
        { key: "hyprland", label: "hyprland (lua)", out: ".config/hypr/dots-colors.lua", tmpl: "apps/hyprland-colors.lua" },
        { key: "luciole", label: "Luciole", out: ".config/luciole/colors.toml", tmpl: "apps/luciole.toml" },
        { key: "hermes", label: "Hermes Desktop skin", out: ".hermes/skins/dots.yaml", tmpl: "apps/hermes-skin.yaml" }
    ]

    // ---- theme pipeline: settings -> matugen config -> Palette.js + app themes
    // Overlays are exclusive: opening one hides the others (lazer overlay manager behaviour).
    function toggleOverlay(name: string) {
        var was = (name === "settings" && settingsOpen)
                  || (name === "notifications" && notificationsOpen)
                  || (name === "player" && playerOpen)
        if (notificationsOpen && name !== "notifications") markAllRead()
        settingsOpen = false
        notificationsOpen = false
        playerOpen = false
        if (was) {
            if (name === "notifications") markAllRead()
            return
        }
        if (name === "settings") settingsOpen = true
        else if (name === "notifications") { flushToasts(); notificationsOpen = true }
        else if (name === "player") playerOpen = true
    }
    function openLauncher() {
        if (notificationsOpen) markAllRead()
        settingsOpen = false
        notificationsOpen = false
        playerOpen = false
        launcherOpen = !launcherOpen
    }

    function applyTheme() {
        var lines = []
        lines.push("[config]")
        lines.push("version_check = false")
        lines.push('prefer = "saturation"')
        lines.push('fallback_color = "#ff66aa"')
        lines.push("")
        lines.push("[templates.palette]")
        lines.push('input_path = "' + st.templatesDir + '/Palette.js.in"')
        lines.push('output_path = "' + st.shellDir + '/Theme/Palette.js"')
        for (var i = 0; i < st.templateList.length; i++) {
            var t = st.templateList[i]
            if (!cfg[t.key]) continue
            lines.push("")
            lines.push("[templates." + t.key + "]")
            lines.push('input_path = "' + st.templatesDir + '/' + t.tmpl + '"')
            lines.push('output_path = "' + st.home + '/' + t.out + '"')
        }
        var cfgText = lines.join("\n") + "\n"
        var src = settingsAdapter.source === "color" ? ("color hex '" + settingsAdapter.color + "'") : ('image "' + settingsAdapter.wallpaper + '"')
        var cmd = "mkdir -p '" + st.cacheDir + "' && printf '%s' \"$DOTS_MATUGEN_CFG\" > '" + st.cacheDir + "/matugen.toml'"
        cmd += " && matugen -m " + settingsAdapter.mode + " -t " + settingsAdapter.scheme + " -c '" + st.cacheDir + "/matugen.toml' " + src
        st.themeError = ""
        st.themeRunning = true
        themeProc.environment = { "DOTS_MATUGEN_CFG": cfgText }
        themeProc.command = ["sh", "-c", cmd]
        themeProc.running = true
    }

    // If no wallpaper is set yet, grab the first image from ~/Pictures/wp
    // (preferring wp*.png - the distro wallpaper on Meow Linux).
    function probeWallpaper() {
        if (settingsAdapter.wallpaper !== "") return
        probeProc.running = true
    }

    property FileView settingsFile: FileView {
        id: settingsFile
        path: st.configDir + "/settings.json"
        blockLoading: true
        watchChanges: false
        JsonAdapter {
            id: settingsAdapter
            property string font: "Google Sans"
            property string wallpaper: ""
            property string source: "wallpaper"
            property string color: "#ff66aa"
            property string mode: "dark"
            property string scheme: "scheme-tonal-spot"
            property string quickGlyph: "\uf0e7"      // bolt (FontAwesome)
            property bool wallpaperMotion: true        // osu-style parallax wallpaper
            property bool wallpaperAll: true           // apply wallpapers to every monitor
            property string wallpaperByOutput: "{}"    // {"DP-2": "/path"} when wallpaperAll is off
            property string avatar: ""                 // avatar image (bar + control center quick tile)
            property bool clockSeconds: true           // clock in the bar shows seconds
            property bool showStats: true              // system counters strip in the bar
            property int toastMs: 2500                 // how long a toast stays
            property int brightness: 100               // screen brightness, 5..100
            property bool osdLayout: true              // show the keyboard layout OSD
            property bool autoTheme: true              // regenerate the theme when the wallpaper changes
            property string brightnessBackend: "auto"  // auto | ddc | backlight | dim
            property string wallpaperDir: ""           // empty = ~/Pictures
            property bool clockEnabled: false          // desktop clock widget
            property string clockFormat: "HH:mm"
            property string clockFont: ""              // empty = the UI font
            property int clockSize: 72
            property string clockRole: "accent"        // text | accent | muted (from the palette)
            property real clockX: 120
            property real clockY: 120
            property bool kitty: true
            property bool gtk3: true
            property bool gtk4: true
            property bool btop: true
            property bool helix: true
            property bool alacritty: false
            property bool cava: false
            property bool foot: false
            property bool ghostty: false
            property bool nvim: false
            property bool qt6ct: false
            property bool yazi: false
            property bool zathura: false
            property bool tmux: false
            property bool wezterm: false
            property bool zed: false
            property bool vencord: false
            property bool spicetify: false
            property bool starship: false
            property bool rmpc: false
            property bool television: false
            property bool telegram: false
            property bool hyprland: false
            property bool luciole: true
            property bool hermes: true
        }
        onLoaded: {
            st.probeWallpaper()
        }
        onLoadFailed: function (error) {
            // first start: create the config with defaults, then probe
            Qt.callLater(function () {
                settingsFile.writeAdapter()
                st.probeWallpaper()
            })
        }
    }

    // IPC for binds / scripts:  qs -p <shell> ipc call dots toggleLauncher
    property IpcHandler ipc: IpcHandler {
        id: ipc
        target: "dots"
        function toggleLauncher() { st.openLauncher() }
        function closeLauncher() { st.launcherOpen = false }
        function toggleOverlay(name: string) { st.toggleOverlay(name) }
        function toggleSettings() { st.toggleOverlay("settings") }
        function toggleNotifications() { st.toggleOverlay("notifications") }
        function togglePlayer() { st.toggleOverlay("player") }
        function applyTheme() { st.applyTheme() }
        function setFont(f: string) { st.setFont(f) }
        function setUnread(n: int) { st.unread = n }
        function setBarHover(v: bool) { st.barHovered = v }
        function tooltip(main: string, sub: string, x: real, right: bool) { st.showTooltip(main, sub, x, right) }
        function tooltipMain(main: string, sub: string) { st.showTooltip(main, sub, 300, false) }
        function osd() {
            st.osdVisible = true
            st.osdPingN++
        }
        function volume(notches: real) {
            st.adjustMasterVolume(notches)
        }
        function setWallpaper(path: string, all: bool) { st.applyWallpaper(path, all, "") }
        function setAvatar(path: string) { st.setAvatar(path) }
        function setBrightness(v: real) { st.setBrightness(v) }
        function brightnessUp() { st.setBrightness(st.brightness + 5) }
        function brightnessDown() { st.setBrightness(st.brightness - 5) }
        function layout(text: string) { st.showLayoutOsd(text) }
        function setBrightnessBackend(b: string) { st.setBrightnessBackend(b) }
        function setWallpaperMotion(v: bool) { st.setWallpaperMotion(v) }
        function setWallpaperAll(v: bool) { st.setWallpaperAll(v) }
        function setScheme(s: string) { st.setScheme(s) }
        function setAutoTheme(v: bool) { st.setAutoTheme(v) }
        function setWallpaperDir(p: string) { st.setWallpaperDir(p) }
        function setOsdLayout(v: bool) { st.setOsdLayout(v) }
        function launcherQuery(q: string) { st.launcherQuery = q }
        function clockEnabled(v: bool) { st.setClockEnabled(v) }
        function clockFormat(f: string) { st.setClockFormat(f) }
        function clockFont(f: string) { st.setClockFont(f) }
        function clockSize(s: real) { st.setClockSize(s) }
        function clockRole(r: string) { st.setClockRole(r) }
        function clockPos(x: real, y: real) { st.moveClock(x, y); st.save() }
        function refreshWallpapers() { st.refreshWallpapers() }
        function testNote(summary: string, body: string) {
            st.addNote({ tracked: true, summary: summary, body: body, appName: "test", urgency: 1, dismiss: function () {} })
        }
    }

    property Process probeProc: Process {
        id: probeProc
        command: ["sh", "-c", "for p in \"$HOME/Pictures/wp\"/wp*.png \"$HOME/Pictures/wp\"/wp*.jpg \"$HOME/Pictures/wp\"/*.png \"$HOME/Pictures/wp\"/*.jpg /usr/share/backgrounds/*/*.png; do [ -f \"$p\" ] && { printf '%s\\n' \"$p\"; break; }; done"]
        stdout: StdioCollector {
            id: probeOut
            onStreamFinished: {
                var p = probeOut.text.trim()
                if (p !== "") { settingsAdapter.wallpaper = p; settingsFile.writeAdapter() }
            }
        }
    }

    property Process themeProc: Process {
        id: themeProc
        stdout: StdioCollector { id: themeOut }
        stderr: StdioCollector { id: themeErr }
        onExited: function (exitCode, exitStatus) {
            st.themeRunning = false
            if (exitCode === 0) { try { meowColors.reloadFile() } catch (e) {} }
            if (exitCode !== 0) {
                st.themeError = "matugen failed (" + exitCode + "): " + themeErr.text.slice(0, 200)
            } else {
                st.themesDirty = false
            }
        }
    }
}
