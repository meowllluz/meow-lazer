import QtQuick
import "../Theme/Palette.js" as P
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E

// osu!lazer ToolbarButton: 40x40 square, CornerRadius 6, hover bg fades in 300 OutQuint /
// out 200 Out, click flash 50 -> 800 OutQuint (ToolbarButton.cs).
Item {
    id: root
    property var st
    property string glyph: ""
    property string label: ""
    property bool active: false
    property bool dimmed: false
    signal clicked()

    implicitWidth: T.barHeight
    implicitHeight: T.barHeight

    OsuAnim { id: hover; curve: E.outQuint; to: 0; from: 0 }
    OsuAnim { id: flash; curve: E.outQuint; to: 0; from: 0 }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: T.radiusToolbar
        color: P.a(P.onSurface, 0.14 * hover.value + 0.35 * flash.value)
    }

    // active underline (like the osu! rule under the selected toolbar tab)
    Rectangle {
        visible: root.active
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: 18
        height: 3
        radius: 1.5
        color: P.primary
        opacity: root.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: T.durHoverOut } }
    }

    Text {
        anchors.centerIn: parent
        text: root.label !== "" ? root.label : root.glyph
        font.family: root.label !== "" ? (root.st ? root.st.font : T.defaultFont) : T.iconFamily
        font.pixelSize: root.label !== "" ? 15 : T.iconSize
        font.bold: root.label !== ""
        color: P.onSurface
        opacity: root.dimmed ? 0.5 : 1
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: hover.run(1, T.durHoverIn, E.outQuint)
        onExited: hover.run(0, T.durHoverOut, E.out)
        onClicked: {
            flash.jump(1)
            flash.run(0, T.durFlash, E.outQuint)
            root.clicked()
        }
    }
}
