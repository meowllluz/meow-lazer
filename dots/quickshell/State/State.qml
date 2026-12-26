import QtQuick
import Quickshell
import Quickshell.Io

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
    property int unread: 0
    readonly property string userName: Quickshell.env("USER") || "Guest"
    property var tooltip: null
    function showTooltip(main, sub, x, right) { tooltip = { main: main, sub: sub, x: x, right: right } }
    function hideTooltip() { tooltip = null }
    property bool osdVisible: false
    property string osdGlyph: "\uf028"
    property real osdValue: 0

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
        settingsOpen = false
        notificationsOpen = false
        playerOpen = false
        if (was) return
        if (name === "settings") settingsOpen = true
        else if (name === "notifications") notificationsOpen = true
        else if (name === "player") playerOpen = true
    }
    function openLauncher() {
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
        function osd(value: real) {
            st.osdValue = value
            st.osdVisible = true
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
