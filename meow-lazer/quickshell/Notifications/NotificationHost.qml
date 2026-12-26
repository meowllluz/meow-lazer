import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"

// Toast tray: top-right under the bar, 320 wide column, padding 20.
// A toast stays 2500 ms (12000 ms when important), hovering pauses it, dragging it right
// forwards it to the permanent list (in the notifications drawer), dragging left dismisses it.
PanelWindow {
    id: host
    property var st

    visible: st ? st.toasts.length > 0 : false
    anchors { top: true; right: true }
    margins.top: T.barPx + Math.round(10 * T.uiScale)
    implicitWidth: Math.round(320 * T.uiScale)
    implicitHeight: Math.round((tray.implicitHeight + 28) * T.uiScale)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-notifications-toast"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    NotificationServer {
        id: server
        bodySupported: true
        onNotification: function (n) {
            if (host.st) host.st.addNote(n)
        }
    }

    component ToastItem: Item {
        id: item
        property var st: null
        property var entry: null
        property bool leaving: false

        width: 280
        height: card.height + 10
        Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        OsuAnim { id: out; curve: E.outQuint; from: 0; to: 0 }
        transform: Translate { x: out.value * 320 }
        opacity: 1 - out.value

        NotificationCard {
            id: card
            x: 0
            y: 4
            width: item.width
            st: item.st
            entry: item.entry
            draggable: true
        }

        Timer {
            id: timer
            interval: item.entry && item.entry.important ? 12000 : (item.st ? item.st.toastMs : 2500)
            running: true
            onTriggered: {
                if (hover.hovered) restart()
                else item.runOut()
            }
        }
        HoverHandler {
            id: hover
            onHoveredChanged: if (hover.hovered) timer.restart()
        }
        Timer {
            id: leaveTimer
            interval: 600
            onTriggered: if (item.st && item.entry) item.st.forwardToast(item.entry)
        }
        function runOut() {
            leaving = true
            out.run(1, 600, E.outQuint)
            leaveTimer.restart()
        }
    }

    Item {
        width: host.width / T.uiScale
        height: host.height / T.uiScale
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }

        Column {
            id: tray
            x: 20
            y: 20
            width: 280
            spacing: 0

            Repeater {
                model: host.st ? host.st.toasts : []
                delegate: ToastItem {
                    st: host.st
                    entry: modelData
                }
            }
        }
    }
}
