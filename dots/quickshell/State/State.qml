import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Global state of the shell (instantiated once in shell.qml and passed to every
// window as `st`). Also owns settings.json and the matugen theme pipeline.
QtObject {
    id: st

    // ---- transient UI -------------------------------------------------------
    property bool launcherOpen: false
    property bool settingsOpen: false
    property bool notificationsOpen: false
    property bool playerOpen: false
    property bool barHovered: false
    readonly property string userName: Quickshell.env("USER") || "Guest"
    property var tooltip: null
    function showTooltip(main, sub, x, right) { tooltip = { main: main, sub: sub, x: x, right: right } }
    function hideTooltip() { tooltip = null }
    // ---- volume OSD (VolumeOverlay.cs) ----
    property bool osdVisible: false
    property int osdPingN: 0            // bumped on every volume change -> restarts the 1s hide timer
    property string osdSelected: "master"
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
        if (!osdVisible) osdSelected = "master"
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
    // control center quick tile: any Nerd Font glyph, changeable in settings
    readonly property string quickGlyph: settingsAdapter.quickGlyph

    property bool themesDirty: false
    property bool themeRunning: false
    property string themeError: ""
    readonly property string themeStatus: themeError !== "" ? themeError
        : (themeRunning ? "applying…" : (themesDirty ? "not applied" : "up to date"))

    function save() { settingsFile.writeAdapter() }
    function setFont(f) { settingsAdapter.font = f; save() }
    function setWallpaper(w) { settingsAdapter.wallpaper = w; save() }
    function setMode(m) { settingsAdapter.mode = m; save() }
    function setScheme(s) { settingsAdapter.scheme = s; save() }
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
        { key: "helix", label: "helix", out: ".config/helix/themes/dots.toml", tmpl: "helix.toml.in" }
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
    // (preferring wp*.png — the distro wallpaper on Meow Linux).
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
            property bool kitty: true
            property bool gtk3: true
            property bool gtk4: true
            property bool btop: true
            property bool helix: true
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
            if (exitCode !== 0) {
                st.themeError = "matugen failed (" + exitCode + "): " + themeErr.text.slice(0, 200)
            } else {
                st.themesDirty = false
            }
        }
    }
}
