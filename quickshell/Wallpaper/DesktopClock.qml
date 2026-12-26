import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme"
import "../Components"

// Desktop clock widget: a text block on the wallpaper (bottom layer, below windows).
// The window is fullscreen but its input region is masked to the clock box only, so the rest of
// the desktop stays clickable. Drag the clock to move it (position is stored in settings).
PanelWindow {
    id: dc
    property var st

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-desktop-clock"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    visible: st ? st.clockEnabled : false

    readonly property real px: st ? st.clockX : 120
    readonly property real py: st ? st.clockY : 120
    readonly property string fmt: st && st.clockFormat !== "" ? st.clockFormat : "HH:mm"
    // literal "\n" typed in the format field starts a new line
    readonly property string fmtParsed: fmt.replace(/\\n/g, "\n")
    readonly property string fam: st && st.clockFont !== "" ? st.clockFont : (st ? st.font : M.fontSans)
    readonly property color col: {
        if (!st) return MeowColors.text
        if (st.clockRole === "accent") return MeowColors.accent
        if (st.clockRole === "muted") return MeowColors.muted
        return MeowColors.text
    }

    mask: Region {
        x: Math.max(0, Math.floor(clockBox.x) - 16)
        y: Math.max(0, Math.floor(clockBox.y) - 16)
        width: Math.ceil(clockBox.width) + 32
        height: Math.ceil(clockBox.height) + 32
    }

    SystemClock {
        id: tick
        precision: SystemClock.Seconds
    }

    Item {
        id: clockBox
        x: dc.px
        y: dc.py
        width: clockText.implicitWidth
        height: clockText.implicitHeight

        Text {
            id: clockText
            text: Qt.formatDateTime(tick.date, dc.fmtParsed)
            color: dc.col
            font.family: dc.fam
            font.pixelSize: dc.st ? dc.st.clockSize : 72
            font.bold: true
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -16
            enabled: dc.st ? !dc.st.widgetsLocked : false
            cursorShape: !enabled ? Qt.ArrowCursor : Qt.SizeAllCursor
            property real grabX: 0
            property real grabY: 0
            property real startX: 0
            property real startY: 0
            onPressed: function (m) {
                var g = mapToItem(null, m.x, m.y)
                grabX = g.x
                grabY = g.y
                startX = dc.px
                startY = dc.py
            }
            onPositionChanged: function (m) {
                if (!pressed || !dc.st) return
                var g = mapToItem(null, m.x, m.y)
                dc.st.moveClock(Math.round(startX + (g.x - grabX)), Math.round(startY + (g.y - grabY)))
            }
            onReleased: if (dc.st) dc.st.save()
        }
    }
}
