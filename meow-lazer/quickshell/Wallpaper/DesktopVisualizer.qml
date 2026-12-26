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

    // rendered levels (eased towards the incoming frame)
    property var shown: []
    function feed() {
        var src = levels
        var n = Math.max(src.length, shown.length)
        if (src.length === 0 && shown.length === 0) return
        var next = []
        for (var i = 0; i < src.length; i++) {
            var cur = shown[i] !== undefined ? shown[i] : 0
            next.push(cur + (src[i] - cur) * 0.45)
        }
        shown = next
        canvas.requestPaint()
    }
    Connections {
        target: viz.st
        function onVisDataChanged() { viz.feed() }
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
            renderStrategy: Canvas.Cooperative
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var w = width
                var h = height
                var lv = viz.shown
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
