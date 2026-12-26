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
            width: visible ? 24 : 0
            height: 24
            visible: true

            Rectangle {
                anchors.fill: parent
                radius: M.radiusXs
                color: hover.hovered ? MeowColors.surface2 : "transparent"
                Behavior on color { ColorAnimation { duration: 130 } }
            }
            IconImage {
                anchors.centerIn: parent
                implicitSize: 17
                source: {
                    var ic = item.modelData.icon || ""
                    if (ic === "") return ""
                    if (ic.charAt(0) === "/") return "file://" + ic
                    return Quickshell.iconPath(ic, true)
                }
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
