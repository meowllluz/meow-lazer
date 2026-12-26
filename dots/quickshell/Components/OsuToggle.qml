import QtQuick
import "../Theme/Palette.js" as P

// osu!lazer settings toggle: pill 40x20, primary when on, outline when off.
Item {
    id: root
    property bool checked: false
    signal toggled()

    implicitWidth: 40
    implicitHeight: 20

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? P.primary : "transparent"
        border.width: root.checked ? 0 : 1.5
        border.color: P.outline
        Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutQuint } }
    }
    Rectangle {
        width: 14
        height: 14
        radius: 7
        y: 3
        x: root.checked ? parent.width - width - 3 : 4
        color: root.checked ? P.onPrimary : P.onSurfaceVariant
        Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } }
        Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutQuint } }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
