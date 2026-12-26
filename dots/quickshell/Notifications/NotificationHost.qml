import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import "../Theme/Palette.js" as P
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// Notification popups, top-right under the bar. Cards are OsuAnimatedButton-shaped
// (CornerRadius 10, shadow) and fade in 100 OutQuint / out 500 InQuint.
PanelWindow {
    id: host
    property var st
    property var items: []

    NotificationServer {
        id: server
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: false
        keepOnReload: true
        onNotification: function (n) {
            n.tracked = true
            host.items = [n].concat(host.items).slice(0, 4)
        }
    }

    function dismiss(n) {
        var out = []
        for (var i = 0; i < host.items.length; i++) if (host.items[i] !== n) out.push(host.items[i])
        host.items = out
        n.dismiss()
    }

    visible: items.length > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors { top: true; right: true }
    margins { top: T.barPx + Math.round(8 * T.uiScale); right: 8 }
    implicitWidth: 360
    implicitHeight: column.implicitHeight

    Column {
        id: column
        width: parent.width
        spacing: 8

        Repeater {
            model: host.items
            delegate: Rectangle {
                id: card
                required property var modelData
                required property int index
                width: column.width
                height: body.implicitHeight + 32

                radius: T.radiusCard
                color: P.surfaceContainerHigh
                border.width: 1
                border.color: P.outlineVariant
                opacity: 0
                x: 20
                Component.onCompleted: {
                    opacity = 1
                    x = 0
                }
                Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutQuint } }
                Behavior on x { NumberAnimation { duration: 500; easing.type: Easing.OutQuint } }

                Timer {
                    interval: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout : 5000
                    running: true
                    onTriggered: { card.modelData.expire() }
                }
                Connections {
                    target: card.modelData
                    function onClosed() { host.dismissSilent(card.modelData) }
                }

                Column {
                    id: body
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 14 }
                    spacing: 2
                    Text {
                        width: parent.width - 24
                        text: (card.modelData.appName || "notification")
                        color: P.onSurfaceVariant
                        elide: Text.ElideRight
                        font.family: host.st ? host.st.font : T.defaultFont
                        font.pixelSize: 12
                    }
                    Text {
                        width: parent.width - 24
                        text: card.modelData.summary || ""
                        color: P.onSurface
                        elide: Text.ElideRight
                        font.family: host.st ? host.st.font : T.defaultFont
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Text {
                        width: parent.width - 24
                        visible: (card.modelData.body || "") !== ""
                        text: card.modelData.body || ""
                        color: P.onSurfaceVariant
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        font.family: host.st ? host.st.font : T.defaultFont
                        font.pixelSize: 14
                    }
                }
                Text {
                    anchors { right: parent.right; top: parent.top; margins: 8 }
                    text: "\uf00d"
                    color: P.onSurfaceVariant
                    font.family: T.iconFamily
                    font.pixelSize: 12
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: host.dismiss(card.modelData)
                    }
                }
            }
        }
    }

    function dismissSilent(n) {
        var out = []
        for (var i = 0; i < host.items.length; i++) if (host.items[i] !== n) out.push(host.items[i])
        host.items = out
    }
}
