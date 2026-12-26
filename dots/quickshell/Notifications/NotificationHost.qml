import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// osu.Game/Overlays/NotificationOverlayToastTray.cs
//   the toast tray sits in the overlay column (320 wide, padding 20) at the top right,
//   behind it a vertical gradient Background6 (#18171c) 0.7 -> 0.5
//   a toast stays 2500 ms (12000 ms when important), hovering restarts the timer;
//   when it expires it slides away (600 OutQuint) and lands in the permanent list
PanelWindow {
    id: host
    property var st

    visible: st ? st.toasts.length > 0 : false
    anchors { top: true; right: true }
    margins.top: T.barPx + Math.round(10 * T.uiScale)
    implicitWidth: Math.round(320 * T.uiScale)
    implicitHeight: Math.round((tray.implicitHeight + 40) * T.uiScale)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-notifications-toast"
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
        height: card.height + 6           // DragContainer padding vertical 3

        OsuAnim { id: out; curve: E.outQuint; from: 0; to: 0 }
        transform: Translate { x: out.value * 320 }
        opacity: 1 - out.value

        NotificationCard {
            id: card
            x: 0
            y: 3
            width: item.width
            st: item.st
            entry: item.entry
            draggable: true
        }

        Timer {
            id: timer
            interval: item.entry && item.entry.important ? 12000 : 2500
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
        // card was already dismissed in the tray (check / click) -> drop the row at once
        Connections {
            target: item.st
            function onToastsChanged() {
                if (!item.leaving && item.entry && item.st.toasts.indexOf(item.entry) < 0
                    && item.st.notes.indexOf(item.entry) < 0) {
                    // already gone from the model; nothing to animate
                }
            }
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

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "#b318171c" }   // Background6 @ 0.7
                GradientStop { position: 1.0; color: "#8018171c" }   // Background6 @ 0.5
            }
        }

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
