import QtQuick
import "../Theme/Meow.js" as M
import "../Theme"

// Line-art slider: hairline track, accent fill, round knob. Drag or click the track.
Item {
    id: sl
    property real value: 50
    property real from: 0
    property real to: 100
    signal moved(real v)
    width: 220
    height: 24

    readonly property real frac: (value - from) / Math.max(0.0001, to - from)

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: 0
        width: parent.width
        height: 2
        color: MeowColors.border
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: 0
        width: Math.max(0, Math.min(parent.width, parent.width * sl.frac))
        height: 2
        color: MeowColors.accent
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(parent.width, parent.width * sl.frac)) - width / 2
        width: 12
        height: 12
        radius: 6
        color: MeowColors.bg
        border.width: 2
        border.color: MeowColors.accent
    }
    MouseArea {
        anchors.fill: parent
        anchors.margins: -8
        cursorShape: Qt.PointingHandCursor
        function set(x) {
            var f = Math.max(0, Math.min(1, (x + 8) / sl.width))
            var v = sl.from + f * (sl.to - sl.from)
            sl.value = v
            sl.moved(v)
        }
        onPressed: function (m) { set(m.x) }
        onPositionChanged: function (m) { if (pressed) set(m.x) }
    }
}
