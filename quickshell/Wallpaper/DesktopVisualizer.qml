import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme"
import "../Components"

// Audio visualizer widget on the wallpaper (cava levels via scripts/cava-bridge.py -> State.visData).
// Fullscreen bottom-layer window whose input region is masked to the widget box, so the desktop
// stays clickable; drag to move unless widgets are locked (settings: desktop widgets).
// Styles: bars (thin rounded columns), dots (a dot floating at each bar level), blocks (wide pills).
PanelWindow {
    id: viz
    property var st

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-visualizer"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    visible: st ? st.visEnabled : false

    readonly property real px: st ? st.visX : 160
    readonly property real py: st ? st.visY : 240
    readonly property real ww: st ? st.visWidth : 320
    readonly property real wh: st ? st.visHeight : 48
    readonly property string mode: st ? st.visMode : "bars"
    readonly property bool locked: st ? st.widgetsLocked : true
    readonly property var levels: st ? st.visData : []
    readonly property color col: {
        if (!st) return MeowColors.accent
        if (st.visRole === "text") return MeowColors.text
        if (st.visRole === "muted") return MeowColors.muted
        return MeowColors.accent
    }

    mask: Region {
        x: Math.max(0, Math.floor(box.x) - 14)
        y: Math.max(0, Math.floor(box.y) - 14)
        width: Math.ceil(box.width) + 28
        height: Math.ceil(box.height) + 28
    }

    // physics: every bar is a particle. An incoming jump kicks it upward (visBounce = kick
    // strength, %), gravity (visGravity, 1..100) pulls it back down to the audio level; hitting
    // the top rebounds a little. This also removes the old frame-to-frame flicker: heights only
    // change by velocity*dt, no more jumping straight to the raw sample.
    property var cur: []
    property var vel: []
    property var prevTarget: []
    property real lastT: 0

    function feed() {
        var src = levels
        var n = src.length
        if (n === 0) return
        var now = Date.now()
        var dt = lastT > 0 ? Math.min(0.08, Math.max(0.008, (now - lastT) / 1000)) : 1 / 30
        lastT = now
        var g = (st ? st.visGravity : 35) / 100 * 420
        var bk = (st ? st.visBounce : 100) / 100
        var c = [], v = [], p = []
        var sameLen = cur.length === n
        for (var i = 0; i < n; i++) {
            var L = src[i]
            var ci = sameLen ? cur[i] : 0
            var vi = sameLen ? vel[i] : 0
            var pi = sameLen ? prevTarget[i] : 0
            var d = L - pi
            if (d > 0) vi += d * bk * 9.0
            p.push(L)
            ci += vi * dt
            vi -= g * dt
            if (ci < L) { ci = L; if (vi < 0) vi = 0 }
            if (ci > 100) { ci = 100; vi = -Math.abs(vi) * 0.35 * bk }
            c.push(ci)
            v.push(vi)
        }
        cur = c
        vel = v
        prevTarget = p
        canvas.requestPaint()
    }
    Connections {
        target: viz.st
        function onVisDataChanged() { viz.feed() }
    }
    Connections {
        target: viz.st
        function onVisEnabledChanged() { if (!viz.st.visEnabled) { viz.cur = []; viz.vel = []; viz.prevTarget = []; viz.lastT = 0 } }
    }

    Item {
        id: box
        x: viz.px
        y: viz.py
        width: viz.ww
        height: viz.wh

        Canvas {
            id: canvas
            anchors.fill: parent
            renderStrategy: Canvas.Immediate
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var w = width
                var h = height
                var lv = viz.cur
                var n = lv.length
                if (n === 0) return
                ctx.fillStyle = viz.col
                var slot = w / n
                if (viz.mode === "dots") {
                    var r = Math.max(1.5, Math.min(slot * 0.28, 4))
                    for (var i = 0; i < n; i++) {
                        var v = Math.max(0, Math.min(1, lv[i] / 100))
                        var y = h - r - v * (h - 2 * r)
                        ctx.beginPath()
                        ctx.arc(slot * i + slot / 2, y, r * (0.7 + 0.5 * v), 0, Math.PI * 2)
                        ctx.fill()
                    }
                } else if (viz.mode === "blocks") {
                    var bw = Math.max(2, slot - 3)
                    for (var j = 0; j < n; j++) {
                        var v2 = Math.max(0.04, Math.min(1, lv[j] / 100))
                        var bh = v2 * h
                        var x2 = slot * j + (slot - bw) / 2
                        var rad = Math.min(bw / 2, 5)
                        ctx.beginPath()
                        ctx.moveTo(x2, h)
                        ctx.lineTo(x2, h - bh + rad)
                        ctx.quadraticCurveTo(x2, h - bh, x2 + rad, h - bh)
                        ctx.lineTo(x2 + bw - rad, h - bh)
                        ctx.quadraticCurveTo(x2 + bw, h - bh, x2 + bw, h - bh + rad)
                        ctx.lineTo(x2 + bw, h)
                        ctx.closePath()
                        ctx.fill()
                    }
                } else {
                    var lw = Math.max(1.5, Math.min(slot - 2, slot * 0.55))
                    ctx.lineCap = "round"
                    for (var k = 0; k < n; k++) {
                        var v3 = Math.max(0.04, Math.min(1, lv[k] / 100))
                        var bh2 = v3 * h
                        ctx.beginPath()
                        ctx.lineWidth = lw
                        ctx.moveTo(slot * k + slot / 2, h)
                        ctx.lineTo(slot * k + slot / 2, h - bh2)
                        ctx.strokeStyle = viz.col
                        ctx.stroke()
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -14
            enabled: !viz.locked
            cursorShape: viz.locked ? Qt.ArrowCursor : Qt.SizeAllCursor
            property real grabX: 0
            property real grabY: 0
            property real startX: 0
            property real startY: 0
            onPressed: function (m) {
                var g = mapToItem(null, m.x, m.y)
                grabX = g.x
                grabY = g.y
                startX = viz.px
                startY = viz.py
            }
            onPositionChanged: function (m) {
                if (!pressed || !viz.st) return
                var g = mapToItem(null, m.x, m.y)
                viz.st.moveVis(Math.round(startX + (g.x - grabX)), Math.round(startY + (g.y - grabY)))
            }
            onReleased: if (viz.st) viz.st.save()
        }
    }

    onModeChanged: canvas.requestPaint()
    onColChanged: canvas.requestPaint()
}
