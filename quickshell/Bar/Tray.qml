import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme"

// StatusNotifierItem tray for the bar. Left click: activate (or open the menu when the item has
// only a menu); right click: open its DBus menu.
Row {
    id: tray
    property var st: null
    property var win: null
    spacing: 2
    visible: SystemTray.items.values.length > 0

    Repeater {
        model: SystemTray.items
        delegate: Item {
            id: item
            required property var modelData
            width: 24
            height: 24

            Rectangle {
                anchors.fill: parent
                radius: M.radiusXs
                color: hover.hovered ? MeowColors.surface2 : "transparent"
                Behavior on color { ColorAnimation { duration: 130 } }
            }
            // Quickshell turns SNI IconPixmap into "image://qspixmap/<id>/<n>" URLs, theme icons
            // stay plain names (resolved through Quickshell.iconPath), absolute paths get file://
            property string iconSrc: {
                var ic = item.modelData.icon || ""
                if (ic === "") return ""
                if (ic.indexOf("image://") === 0) return ic
                if (ic.charAt(0) === "/") return "file://" + ic
                return Quickshell.iconPath(ic, true)
            }
            IconImage {
                id: trayIcon
                anchors.centerIn: parent
                implicitSize: 17
                source: item.iconSrc
                visible: status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: trayIcon.status !== Image.Ready
                text: "\uf0e7"
                color: MeowColors.text
                font.family: T.iconFamily
                font.pixelSize: 15
            }
            HoverHandler { id: hover }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: function (mouse) {
                    var it = item.modelData
                    if (mouse.button === Qt.RightButton || it.onlyMenu) {
                        if (it.hasMenu) it.display(tray.win, 0, tray.win.height)
                        else it.activate()
                    } else it.activate()
                }
                onWheel: function (wheel) {
                    item.modelData.scroll(wheel.angleDelta.y > 0 ? 1 : -1, false)
                }
            }
        }
    }
}
