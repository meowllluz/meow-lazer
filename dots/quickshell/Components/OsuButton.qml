import QtQuick
import "../Theme/Palette.js" as P
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E

// osu!lazer OsuButton: height 40, CornerRadius 5. hover: additive white to 0.2 in 40ms OutQuint
// then settles to 0.1 in 800ms; out 800. press: scale 0.9 (4000, OutQuint) -> release 1 (1000, OutElastic).
Item {
    id: root
    property var st
    property string text: ""
    property color bg: P.primary
    property color fg: P.onPrimary
    property bool enabled: true
    property bool expanded: false
    signal clicked()

    implicitHeight: T.buttonHeight
    implicitWidth: label.implicitWidth + 36
    opacity: enabled ? 1 : 0.35
    scale: bounce.value

    OsuAnim { id: hover; curve: E.outQuint; to: 0; from: 0 }
    OsuAnim { id: flash; curve: E.outQuint; to: 0; from: 0 }
    OsuAnim { id: bounce; curve: E.outQuad; to: 1; from: 1 }

    Rectangle {
        anchors.fill: parent
        radius: T.radius
        color: root.bg
    }
    Rectangle {
        anchors.fill: parent
        radius: T.radius
        color: P.a("#ffffff", 0.1 * hover.value + 0.5 * flash.value)
    }
    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        font.family: root.st ? root.st.font : T.defaultFont
        font.pixelSize: 16
        font.bold: true
        color: root.fg
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onEntered: {
            hover.run(0.2, 40, E.outQuint)
            settleTimer.restart()
        }
        onExited: { settleTimer.stop(); hover.run(0, 800, E.outQuint) }
        onPressed: bounce.run(0.9, 4000, E.outQuint)
        onReleased: bounce.run(1, 1000, E.outElastic)
        onClicked: {
            flash.jump(0.5)
            flash.run(0, 500, E.outQuint)
            root.clicked()
        }
    }
    Timer {
        id: settleTimer
        interval: 40
        onTriggered: hover.run(0.1, 800, E.outQuint)
    }
}
