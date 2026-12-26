import QtQuick
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Theme"

// Line-art switch: hairline track, accent fill when on, knob slides with the spring curve.
Item {
    id: sw
    property bool checked: false
    signal toggled()
    width: 38
    height: 20

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: sw.checked ? MeowColors.accentFill : MeowColors.surface2
        border.width: 1
        border.color: sw.checked ? MeowColors.accentFill : MeowColors.border
        Behavior on color { ColorAnimation { duration: 180 } }
        Rectangle {
            y: 3
            width: 14
            height: 14
            radius: 7
            color: sw.checked ? MeowColors.onFill : MeowColors.muted
            x: sw.checked ? parent.width - 17 : 3
            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
        }
    }
    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled()
    }
}
