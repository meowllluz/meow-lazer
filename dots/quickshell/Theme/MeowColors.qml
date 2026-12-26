pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Live shell palette. matugen rewrites Theme/Palette.js from the wallpaper / theme colour
// (State.applyTheme); this singleton parses that file and maps the material roles onto the
// shell colour tokens, so every MeowColors.* binding in the shell follows the wallpaper.
// The fallbacks are the original Meow Linux design tokens (DESIGN.md) for the first start.
QtObject {
    id: c

    property color bg: "#14110F"
    property color surface: "#1D1916"
    property color surface2: "#27211D"
    property color border: "#3A322B"
    property color text: "#F2EADB"
    property color muted: "#B5A897"
    property color accent: "#FF6B93"
    property color accentFill: "#FF5C8A"
    property color onFill: "#171310"
    property color word: "#221C17"
    property bool ready: false

    property FileView file: FileView {
        id: fv
        path: Quickshell.shellDir + "/Theme/Palette.js"
        blockLoading: true
        watchChanges: true
        onLoaded: c.parse()
        onFileChanged: { fv.reload(); c.parse() }
    }

    function reloadFile() {
        try { fv.reload() } catch (e) {}
        c.parse()
    }

    function parse() {
        var t = ""
        try { t = fv.text() } catch (e) { return }
        if (!t || t.length < 10) return
        var v = {}
        var re = /^var\s+([A-Za-z0-9_]+)\s*=\s*"([^"]*)"/gm
        var m
        while ((m = re.exec(t)) !== null) v[m[1]] = m[2]
        if (!v.surface || !v.primary) return
        function pick(key, fb) {
            var x = v[key]
            return (x && x.charAt(0) === "#" && x.length >= 7) ? x : fb
        }
        c.bg = pick("surface", "#14110F")
        c.surface = pick("surfaceContainerLow", c.bg)
        c.surface2 = pick("surfaceContainerHigh", c.surface)
        c.border = pick("outlineVariant", "#3A322B")
        c.text = pick("onSurface", "#F2EADB")
        c.muted = pick("onSurfaceVariant", "#B5A897")
        c.accent = pick("primary", "#FF6B93")
        c.accentFill = pick("primary", "#FF5C8A")
        c.onFill = pick("onPrimary", "#171310")
        c.word = pick("surfaceContainerHighest", "#221C17")
        c.ready = true
    }

    Component.onCompleted: parse()
}
