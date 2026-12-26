import QtQuick
import Quickshell
import Quickshell.Services.UPower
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
    property string launcherMode: "apps"      // apps | wallpapers (requests the launcher's mode)
    property bool userMenuOpen: false
    // session action OSD: "logout" -> show the OSD for a moment, then run the action
    property string sessionOsd: ""
    // built-in lock screen (Osd/LockScreen.qml)
    property bool locked: false
    function startSession(kind) {
        if (kind === "lock") { st.lockScreen(); return }
        st.sessionOsd = kind
        sessionTimer.restart()
    }
    function lockScreen() {
        var c = (settingsAdapter.cmdLock || "").trim()
        if (c !== "") { Quickshell.execDetached(["sh", "-c", c]); return }
        st.userMenuOpen = false
        st.launcherOpen = false; st.settingsOpen = false; st.notificationsOpen = false; st.playerOpen = false
        st.locked = true
    }
    function unlock() { st.locked = false }
    // user editable power commands (empty lock = built-in lock screen, empty logout = built-in OSD)
    readonly property string cmdLock: settingsAdapter.cmdLock
    readonly property string cmdSleep: settingsAdapter.cmdSleep
    readonly property string cmdLogout: settingsAdapter.cmdLogout
    readonly property string cmdReboot: settingsAdapter.cmdReboot
    readonly property string cmdPoweroff: settingsAdapter.cmdPoweroff
    function setCmd(name, v) {
        if (name === "lock") settingsAdapter.cmdLock = v
        else if (name === "sleep") settingsAdapter.cmdSleep = v
        else if (name === "logout") settingsAdapter.cmdLogout = v
        else if (name === "reboot") settingsAdapter.cmdReboot = v
        else if (name === "poweroff") settingsAdapter.cmdPoweroff = v
        save()
    }
    function runPower(name) {
        var c = ""
        if (name === "lock") c = settingsAdapter.cmdLock
        else if (name === "sleep") c = settingsAdapter.cmdSleep
        else if (name === "logout") c = settingsAdapter.cmdLogout
        else if (name === "reboot") c = settingsAdapter.cmdReboot
        else if (name === "poweroff") c = settingsAdapter.cmdPoweroff
        c = (c || "").trim()
        if (name === "lock") { lockScreen(); return }
        if (name === "logout") {
            if (c === "") startSession("logout")
            else Quickshell.execDetached(["sh", "-c", c])
            return
        }
        if (c === "") {
            if (name === "sleep") Quickshell.execDetached(["systemctl", "suspend"])
            else if (name === "reboot") Quickshell.execDetached(["systemctl", "reboot"])
            else if (name === "poweroff") Quickshell.execDetached(["systemctl", "poweroff"])
            return
        }
        Quickshell.execDetached(["sh", "-c", c])
    }
    property Timer sessionTimer: Timer {
        id: sessionTimer
        interval: 950
        onTriggered: {
            var k = st.sessionOsd
            st.sessionOsd = ""
            if (k === "lock") Quickshell.execDetached(["loginctl", "lock-session"])
            else if (k === "logout") st.logout()
        }
    }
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
    // ---- compositor session state ----
    // wsIds / activeWs / fullscreenActive come from scripts/hypr-state.py (Hyprland); switching
    // workspaces has fallbacks for niri and sway, and stays local-only without a compositor.
    property var wsIds: [1, 2, 3, 4]
    property int activeWs: 1
    property bool fullscreenActive: false
    property string compositor: "none"
    property Process compDetect: Process {
        command: ["sh", "-c", "if command -v hyprctl >/dev/null 2>&1 && hyprctl version >/dev/null 2>&1; then echo hyprland; elif command -v niri >/dev/null 2>&1 && niri msg version >/dev/null 2>&1; then echo niri; elif command -v swaymsg >/dev/null 2>&1 && swaymsg -t get_version >/dev/null 2>&1; then echo sway; else echo none; fi"]
        stdout: StdioCollector { onStreamFinished: st.compositor = text.trim() }
    }
    property Process hyprState: Process {
        command: ["python3", "-u", st.shellDir + "/scripts/hypr-state.py"]
        stdout: SplitParser {
            onRead: function (line) {
                if (line.indexOf("ws>>") === 0) {
                    var parts = line.slice(4).split("|")
                    var ids = parts[0] === "" ? [] : parts[0].split(",").map(function (x) { return parseInt(x) })
                    if (ids.length > 0) st.wsIds = ids
                    var a = parseInt(parts[1])
                    if (a) st.activeWs = a
                } else if (line.indexOf("fullscreen>>") === 0) {
                    st.fullscreenActive = line.slice(12).trim() === "1"
                } else if (line.indexOf("layout>>") === 0) {
                    var code = line.slice(8).trim()
                    if (code !== "" && code !== st.layoutLabel) st.showLayoutOsd(code)
                }
            }
        }
    }
    function switchWorkspace(id) {
        st.activeWs = id
        if (st.compositor === "hyprland") Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + id + " })"])
        else if (st.compositor === "niri") Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", "" + id])
        else if (st.compositor === "sway") Quickshell.execDetached(["swaymsg", "workspace", "" + id])
    }
    function cycleWorkspace(dir) {
        if (st.compositor === "hyprland") Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = \"e" + (dir > 0 ? "+1" : "-1") + "\" })"])
        else if (st.compositor === "niri") Quickshell.execDetached(["niri", "msg", "action", dir > 0 ? "focus-workspace-down" : "focus-workspace-up"])
        else if (st.compositor === "sway") Quickshell.execDetached(["swaymsg", "workspace", dir > 0 ? "next" : "prev"])
        else {
            var ids = st.wsIds
            var i = Math.max(0, ids.indexOf(st.activeWs))
            st.activeWs = ids[(i + dir + ids.length) % ids.length]
        }
    }
    property real userMenuRight: 0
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
        if (notificationsOpen || settingsAdapter.dnd) notes = notes.concat([e])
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
    // things that must follow the loaded settings (not the adapter defaults): the palette source
    // and the visualizer process. Called again from settingsFile.onLoaded, because the adapter
    // is only filled when the file has been read — on a fresh login the first Component.onCompleted
    // still sees the defaults, which is why the matugen theme and the widget toggles looked lost.
    function applySettings() {
        MeowColors.useMatugen = settingsAdapter.themeEnabled
        restartVis()
    }
    Component.onCompleted: {
        applySettings()
        refreshWallpapers(); brightDetect.running = true; ffProbe.running = true; obsProbe.running = true
        compDetect.running = true; hyprState.running = true
    }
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
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")) + "/meow-lazer"
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")) + "/meow-lazer"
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
    readonly property bool themeEnabled: settingsAdapter.themeEnabled
    readonly property string launcherView: settingsAdapter.launcherView
    readonly property bool wallAnim: settingsAdapter.wallAnim
    readonly property bool widgetsLocked: settingsAdapter.widgetsLocked
    readonly property bool hotCorners: settingsAdapter.hotCorners
    readonly property string barLayer: settingsAdapter.barLayer
    readonly property string userPrefix: settingsAdapter.userPrefix
    readonly property bool visEnabled: settingsAdapter.visEnabled
    readonly property string visMode: settingsAdapter.visMode
    readonly property int visBars: settingsAdapter.visBars
    readonly property int visWidth: settingsAdapter.visWidth
    readonly property int visHeight: settingsAdapter.visHeight
    readonly property string visRole: settingsAdapter.visRole
    readonly property int visGravity: settingsAdapter.visGravity
    readonly property int visBounce: settingsAdapter.visBounce
    readonly property real visX: settingsAdapter.visX
    readonly property real visY: settingsAdapter.visY
    function setThemeEnabled(v) {
        settingsAdapter.themeEnabled = v; save()
        MeowColors.useMatugen = v
        if (v) applyTheme()
    }
    function setLauncherView(v) { settingsAdapter.launcherView = v; save() }
    function setWallAnim(v) { settingsAdapter.wallAnim = v; save() }
    function setWidgetsLocked(v) { settingsAdapter.widgetsLocked = v; save() }
    function setHotCorners(v) { settingsAdapter.hotCorners = v; save() }
    function setBarLayer(v) { settingsAdapter.barLayer = v; save() }
    function setUserPrefix(v) { settingsAdapter.userPrefix = v; save() }
    function setVisEnabled(v) { settingsAdapter.visEnabled = v; save(); st.restartVis() }
    function setVisMode(v) { settingsAdapter.visMode = v; save() }
    function setVisBars(v) { settingsAdapter.visBars = Math.max(4, Math.min(128, Math.round(v))); save(); st.restartVis() }
    function setVisWidth(v) { settingsAdapter.visWidth = Math.max(80, Math.min(1200, Math.round(v))); save() }
    function setVisHeight(v) { settingsAdapter.visHeight = Math.max(8, Math.min(300, Math.round(v))); save() }
    function setVisRole(v) { settingsAdapter.visRole = v; save() }
    function setVisGravity(v) { settingsAdapter.visGravity = Math.max(1, Math.min(100, Math.round(v))); save() }
    function setVisBounce(v) { settingsAdapter.visBounce = Math.max(10, Math.min(200, Math.round(v))); save() }
    function moveVis(x, y) {
        settingsAdapter.visX = Math.max(0, Math.round(x))
        settingsAdapter.visY = Math.max(0, Math.round(y))
    }
    // ---- session / power ----
    readonly property string powerProfile: PowerProfiles.profile === PowerProfile.Performance ? "performance"
        : (PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver" : "balanced")
    function setPowerProfile(n) {
        PowerProfiles.profile = n === "performance" ? PowerProfile.Performance
            : (n === "power-saver" ? PowerProfile.PowerSaver : PowerProfile.Balanced)
    }
    function runDetached(args) { Quickshell.execDetached(args) }
    function logout() {
        // ask Hyprland to exit; only if there is no Hyprland fall back to logind. Never pkill by
        // name here: that could take down a different compositor instance.
        Quickshell.execDetached(["sh", "-c", "if command -v hyprctl >/dev/null 2>&1 && hyprctl version >/dev/null 2>&1; then hyprctl dispatch exit >/dev/null 2>&1 || hyprctl dispatch 'hl.dsp.exit()' >/dev/null 2>&1; else loginctl terminate-session \"${XDG_SESSION_ID:-$(loginctl show-user \"$USER\" -p Sessions --value 2>/dev/null | awk '{print $1}')}\"; fi"])
    }
    // ---- audio visualizer (cava) ----
    property var visData: []
    property bool _visWanted: false
    property Process visProc: Process {
        stdout: SplitParser {
            onRead: function (line) {
                if (line.indexOf("v>>") !== 0) return
                var parts = line.slice(3).split(" ")
                var out = []
                for (var i = 0; i < parts.length; i++) {
                    var v = parseFloat(parts[i])
                    if (!isNaN(v)) out.push(v)
                }
                st.visData = out
            }
        }
        onRunningChanged: if (!running && st._visWanted) visRestart.restart()
    }
    property Timer visRestart: Timer { id: visRestart; interval: 900; onTriggered: st.restartVis() }
    function restartVis() {
        visProc.running = false
        st._visWanted = st.visEnabled
        st.visData = []
        if (!st.visEnabled) return
        visProc.command = ["python3", "-u", st.shellDir + "/scripts/cava-bridge.py", "" + st.visBars]
        visProc.running = true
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
    readonly property bool dnd: settingsAdapter.dnd
    function setDnd(v) { settingsAdapter.dnd = v; save() }
    function screens0() { return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "" }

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

    // firefox profile dir (first *.default* dir), needed for the firefox template
    property string firefoxProfile: ""
    property Process ffProbe: Process {
        command: ["sh", "-c", "ls -d \"$HOME\"/.mozilla/firefox/*.default* 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: { st.firefoxProfile = text.trim() }
        }
    }

    // obsidian vault (first ~/*/.obsidian found): the snippet lands in <vault>/.obsidian/snippets/
    property string obsidianVault: ""
    property Process obsProbe: Process {
        command: ["sh", "-c", "find \"$HOME\" -maxdepth 3 -name .obsidian -type d 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                var p = text.trim()
                st.obsidianVault = p.endsWith("/.obsidian") ? p.slice(0, -10) : ""
            }
        }
    }

    // Only enabled templates are written into the generated matugen config.
    readonly property var templateList: [
        { key: "kitty", label: "kitty", out: ".config/kitty/themes/meow.conf", tmpl: "kitty.conf.in" },
        { key: "gtk3", label: "GTK 3", out: ".config/gtk-3.0/meow.css", tmpl: "gtk3.css.in" },
        { key: "gtk4", label: "GTK 4", out: ".config/gtk-4.0/meow.css", tmpl: "gtk4.css.in" },
        { key: "btop", label: "btop", out: ".config/btop/themes/meow.theme", tmpl: "btop.theme.in" },
        { key: "helix", label: "helix", out: ".config/helix/themes/meow.toml", tmpl: "helix.toml.in" },
        { key: "alacritty", label: "alacritty", out: ".config/alacritty/themes/meow.toml", tmpl: "apps/alacritty.toml" },
        { key: "cava", label: "cava", out: ".config/cava/themes/meow", tmpl: "apps/cava.ini" },
        { key: "foot", label: "foot", out: ".config/foot/themes/meow", tmpl: "apps/foot.ini" },
        { key: "ghostty", label: "ghostty", out: ".config/ghostty/themes/meow", tmpl: "apps/ghostty" },
        { key: "nvim", label: "neovim", out: ".config/nvim/colors/meow.vim", tmpl: "apps/nvim.vim" },
        { key: "qt6ct", label: "Qt 6ct", out: ".config/qt6ct/colors/meow.conf", tmpl: "apps/qt6ct.conf" },
        { key: "yazi", label: "yazi", out: ".config/yazi/theme.toml", tmpl: "apps/yazi.toml" },
        { key: "zathura", label: "zathura", out: ".config/zathura/meow-colors", tmpl: "apps/zathura" },
        { key: "tmux", label: "tmux", out: ".config/tmux/meow.conf", tmpl: "apps/tmux.conf" },
        { key: "wezterm", label: "wezterm", out: ".config/wezterm/meow.toml", tmpl: "apps/wezterm.toml" },
        { key: "zed", label: "zed", out: ".config/zed/themes/meow.json", tmpl: "apps/zed.json" },
        { key: "vencord", label: "vencord css", out: ".config/Vencord/themes/meow.css", tmpl: "apps/vencord.css" },
        { key: "spicetify", label: "spicetify", out: ".config/spicetify/Themes/meow/color.ini", tmpl: "apps/spicetify.ini" },
        { key: "starship", label: "starship", out: ".config/starship-meow.toml", tmpl: "apps/starship.toml" },
        { key: "rmpc", label: "rmpc", out: ".config/rmpc/themes/meow.ron", tmpl: "apps/rmpc.ron" },
        { key: "television", label: "television", out: ".config/television/themes/meow.toml", tmpl: "apps/television.toml" },
        { key: "telegram", label: "telegram (import)", out: ".config/meow-lazer/telegram-meow.tdesktop-theme", tmpl: "apps/telegram.tdesktop-theme" },
        { key: "hyprland", label: "hyprland (lua)", out: ".config/hypr/meow-colors.lua", tmpl: "apps/hyprland-colors.lua" },
        { key: "luciole", label: "Luciole", out: ".config/luciole/colors.toml", tmpl: "apps/luciole.toml" },
        { key: "hermes", label: "Hermes Desktop skin", out: ".hermes/skins/meow.yaml", tmpl: "apps/hermes-skin.yaml" },
        { key: "pywalfox", label: "pywalfox", out: ".cache/wal/colors.json", tmpl: "apps/pywalfox-colors.json", post: "command -v pywalfox >/dev/null && pywalfox update" },
        { key: "firefox", label: "firefox (profile)", out: "", tmpl: "apps/firefox-colors.css" },
        { key: "aerc", label: "aerc", out: ".config/aerc/stylesets/meow", tmpl: "apps/aerc" },
        { key: "clipse", label: "clipse", out: ".config/clipse/meow.json", tmpl: "apps/clipse_theme.json" },
        { key: "colorscss", label: "colors.css", out: ".config/meow-lazer/colors.css", tmpl: "apps/colors.css" },
        { key: "ghostwriter", label: "ghostwriter", out: ".config/ghostwriter/themes/meow.json", tmpl: "apps/ghostwriter.json" },
        { key: "heroic", label: "heroic", out: ".config/heroic/themes/meow.css", tmpl: "apps/heroic.css" },
        { key: "hyprwat", label: "hyprwat", out: ".config/hyprwat/meow.toml", tmpl: "apps/hyprwat-colors.toml" },
        { key: "kvantum", label: "kvantum (kvconfig)", out: ".config/Kvantum/meow/meow.kvconfig", tmpl: "apps/kvantum-colors.kvconfig" },
        { key: "kvantumsvg", label: "kvantum (svg)", out: ".config/Kvantum/meow/meow.svg", tmpl: "apps/kvantum-colors.svg" },
        { key: "micro", label: "micro", out: ".config/micro/colorschemes/meow.micro", tmpl: "apps/micro.micro" },
        { key: "niri", label: "niri", out: ".config/niri/meow-colors.kdl", tmpl: "apps/niri-colors.kdl" },
        { key: "opencode", label: "opencode", out: ".config/opencode/themes/meow.json", tmpl: "apps/opencode-colors.json" },
        { key: "prismlauncher", label: "PrismLauncher", out: ".local/share/PrismLauncher/themes/meow.json", tmpl: "apps/prismlauncher.json" },
        { key: "system24", label: "discord (system24)", out: ".config/Vencord/themes/meow-system24.css", tmpl: "apps/system24.css" },
        { key: "vivaldi", label: "vivaldi", out: ".config/meow-lazer/vivaldi.css", tmpl: "apps/vivaldi.css" },
        { key: "winterm", label: "Windows Terminal", out: ".config/meow-lazer/windows-term.json", tmpl: "apps/windows_term.json" },
        { key: "wine", label: "wine", out: ".config/meow-lazer/meow.reg", tmpl: "apps/wine.reg" },
        { key: "zenchrome", label: "zen (userChrome)", out: ".config/meow-lazer/zen-userChrome.css", tmpl: "apps/zen-userchrome.css" },
        { key: "zencontent", label: "zen (userContent)", out: ".config/meow-lazer/zen-userContent.css", tmpl: "apps/zen-usercontent.css" },
        { key: "obs", label: "OBS Studio", out: ".config/obs-studio/themes/meow.obt", tmpl: "apps/obs.obt" },
        { key: "obsidian", label: "obsidian snippet", out: "", tmpl: "apps/obsidian.css" },
        { key: "gnome", label: "gnome-shell", out: ".local/share/themes/meow/gnome-shell/gnome-shell.css", tmpl: "apps/gnome-shell.css" },
        { key: "mcfly", label: "mcfly", out: ".config/meow-lazer/mcfly.toml", tmpl: "apps/mcfly.toml" },
        { key: "steam", label: "steam", out: ".config/meow-lazer/steam.css", tmpl: "apps/steam.css" },
        { key: "zellij", label: "zellij", out: ".config/zellij/themes/meow.kdl", tmpl: "apps/zellij-theme.kdl.tera" },
        { key: "labwc", label: "labwc", out: ".config/labwc/themerc-override", tmpl: "apps/labwc" },
        { key: "cosmic", label: "cosmic", out: ".config/matugen/themes/meow_cosmic.theme.ron", tmpl: "apps/cosmic_theme.ron", post: "python3 \"{T}/apps/cosmic_postprocess.py\" \"$HOME/.config/matugen/themes/meow_cosmic.theme.ron\"" },
        { key: "sway", label: "sway", out: ".config/sway/meow-colors.conf", tmpl: "apps/sway.conf" },
        { key: "mango", label: "mangowc", out: ".config/mango/meow-colors.conf", tmpl: "apps/mango.conf" }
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
        userMenuOpen = false
        if (was) {
            if (name === "notifications") markAllRead()
            return
        }
        if (name === "settings") settingsOpen = true
        else if (name === "notifications") { flushToasts(); notificationsOpen = true }
        else if (name === "player") playerOpen = true
    }
    function openLauncher() {
        launcherMode = "apps"
        userMenuOpen = false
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
            if (t.out === "") continue          // dynamic output (firefox profile, obsidian vault)
            lines.push("")
            lines.push("[templates." + t.key + "]")
            lines.push('input_path = "' + st.templatesDir + '/' + t.tmpl + '"')
            lines.push('output_path = "' + st.home + '/' + t.out + '"')
        }
        if (cfg.obsidian && st.obsidianVault !== "") {
            lines.push("")
            lines.push("[templates.obsidian]")
            lines.push('input_path = "' + st.templatesDir + '/apps/obsidian.css"')
            lines.push('output_path = "' + st.obsidianVault + '/.obsidian/snippets/meow.css"')
        }
        if (cfg.firefox && st.firefoxProfile !== "") {
            lines.push("")
            lines.push("[templates.firefox]")
            lines.push('input_path = "' + st.templatesDir + '/apps/firefox-colors.css"')
            lines.push('output_path = "' + st.firefoxProfile + '/chrome/colors.css"')
        }
        var cfgText = lines.join("\n") + "\n"
        var src = settingsAdapter.source === "color" ? ("color hex '" + settingsAdapter.color + "'") : ('image "' + settingsAdapter.wallpaper + '"')
        // matugen only creates the last directory of an output path, so every parent is made here
        // first; a missing folder used to abort the rest of the render (permission denied)
        var mk = "mkdir -p '" + st.cacheDir + "'"
        for (var j = 0; j < st.templateList.length; j++) {
            var e2 = st.templateList[j]
            if (!cfg[e2.key]) continue
            var outp = e2.out !== "" ? (st.home + "/" + e2.out) : ""
            if (outp === "" && e2.key === "obsidian" && st.obsidianVault !== "") outp = st.obsidianVault + "/.obsidian/snippets/x.css"
            if (outp === "" && e2.key === "firefox" && st.firefoxProfile !== "") outp = st.firefoxProfile + "/chrome/colors.css"
            if (outp === "") continue
            var dir = outp.slice(0, outp.lastIndexOf("/"))
            if (dir !== "") mk += " && mkdir -p '" + dir + "'"
        }
        var cmd = mk + " && printf '%s' \"$DOTS_MATUGEN_CFG\" > '" + st.cacheDir + "/matugen.toml'"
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
            property string cmdLock: ""                // empty = built-in lock screen
            property string cmdSleep: "systemctl suspend"
            property string cmdLogout: ""              // empty = built-in logout (OSD + hyprctl exit)
            property string cmdReboot: "systemctl reboot"
            property string cmdPoweroff: "systemctl poweroff"
            property bool dnd: false                   // mute: notifications go straight to the list, no toasts
            property bool themeEnabled: false          // false = DESIGN.md tokens, true = palette from the wallpaper
            property string launcherView: "list"       // list | grid
            property bool wallAnim: true               // slide-in animation when the wallpaper changes
            property bool widgetsLocked: false         // desktop widgets (clock, visualizer) cannot be dragged
            property bool hotCorners: false            // top-left = settings, top-right = notifications
            property string barLayer: "top"            // top | overlay  (wlr-layer-shell layer of the bar)
            property string userPrefix: ""             // text shown before the user name in the bar
            property bool visEnabled: false            // audio visualizer widget
            property string visMode: "bars"            // bars | dots | blocks
            property int visBars: 32                   // bar count
            property int visWidth: 320                 // widget width (px)
            property int visHeight: 48                 // tallest bar (px)
            property string visRole: "accent"          // accent | text | muted
            property int visGravity: 35                // fall speed of the bars (1..100)
            property int visBounce: 100                // kick strength on jumps / rebound (10..200 %)
            property real visX: 160
            property real visY: 240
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
            property bool hyprland: true
            property bool luciole: true
            property bool hermes: true
            property bool pywalfox: false
            property bool firefox: false
            property bool aerc: false
            property bool clipse: false
            property bool colorscss: false
            property bool ghostwriter: false
            property bool heroic: false
            property bool hyprwat: false
            property bool kvantum: false
            property bool kvantumsvg: false
            property bool micro: false
            property bool niri: false
            property bool opencode: false
            property bool prismlauncher: false
            property bool system24: false
            property bool vivaldi: false
            property bool winterm: false
            property bool wine: false
            property bool zenchrome: false
            property bool zencontent: false
            property bool obs: false
            property bool obsidian: false
            property bool gnome: false
            property bool mcfly: false
            property bool steam: false
            property bool zellij: false
            property bool labwc: false
            property bool cosmic: false
            property bool sway: false
            property bool mango: false
        }
        onLoaded: {
            st.applySettings()
            st.probeWallpaper()
        }
        onLoadFailed: function (error) {
            // first start: create the config with defaults, then probe
            Qt.callLater(function () {
                settingsFile.writeAdapter()
                st.applySettings()
                st.probeWallpaper()
            })
        }
    }

    // IPC for binds / scripts:  qs -p <shell> ipc call meow-lazer toggleLauncher
    property IpcHandler ipc: IpcHandler {
        id: ipc
        target: "meow-lazer"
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
        function toggleLauncherWall() {
            if (st.launcherOpen && st.launcherMode === "wallpapers") { st.launcherOpen = false; return }
            st.launcherMode = "wallpapers"
            st.launcherOpen = true
        }
        function toggleDnd() { st.setDnd(!st.dnd) }
        function closePanels() { st.launcherOpen = false; st.settingsOpen = false; st.notificationsOpen = false; st.playerOpen = false; st.userMenuOpen = false }
        function randomWallpaper() {
            var ws = st.wallpapers
            if (ws.length === 0) return
            var i = Math.floor(Math.random() * ws.length)
            st.applyWallpaper(ws[i], st.wallpaperAll, st.screens0())
        }
        function toggleUserMenu() { st.userMenuOpen = !st.userMenuOpen }
        function setLauncherView(v: string) { st.setLauncherView(v) }
        function setWallAnim(v: bool) { st.setWallAnim(v) }
        function setWidgetsLocked(v: bool) { st.setWidgetsLocked(v) }
        function setHotCorners(v: bool) { st.setHotCorners(v) }
        function setBarLayer(v: string) { st.setBarLayer(v) }
        function setUserPrefix(v: string) { st.setUserPrefix(v) }
        function setThemeEnabled(v: bool) { st.setThemeEnabled(v) }
        function setVisEnabled(v: bool) { st.setVisEnabled(v) }
        function setVisMode(v: string) { st.setVisMode(v) }
        function setVisBars(v: real) { st.setVisBars(v) }
        function setVisWidth(v: real) { st.setVisWidth(v) }
        function setVisHeight(v: real) { st.setVisHeight(v) }
        function setVisRole(v: string) { st.setVisRole(v) }
        function setVisGravity(v: real) { st.setVisGravity(v) }
        function setVisBounce(v: real) { st.setVisBounce(v) }
        function session(kind: string) { st.startSession(kind) }
        function lock() { st.lockScreen() }
        function unlock() { st.unlock() }
        function runPower(name: string) { st.runPower(name) }
        function setCmd(name: string, v: string) { st.setCmd(name, v) }
        function visPos(x: real, y: real) { st.moveVis(x, y); st.save() }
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
            if (exitCode === 0) {
                try { MeowColors.reloadFile() } catch (e) {}
                // post hooks + firefox website css copy
                for (var i = 0; i < st.templateList.length; i++) {
                    var e = st.templateList[i]
                    if (e.post && cfg[e.key]) Quickshell.execDetached(["sh", "-c", e.post.replace("{T}", st.templatesDir)])
                }
                if (cfg.firefox && st.firefoxProfile !== "")
                    Quickshell.execDetached(["sh", "-c", "mkdir -p '" + st.firefoxProfile + "/chrome/websites' && cp '" + st.templatesDir + "/websites/'*.css '" + st.firefoxProfile + "/chrome/websites/'"])
            }
            if (exitCode !== 0) {
                st.themeError = "matugen failed (" + exitCode + "): " + themeErr.text.slice(0, 200)
            } else {
                st.themesDirty = false
            }
        }
    }
}
