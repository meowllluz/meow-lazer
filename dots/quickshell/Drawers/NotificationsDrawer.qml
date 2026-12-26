import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Notifications"

// osu.Game/Overlays/NotificationOverlay.cs + NotificationSection.cs
//   WIDTH 320, full height, slides in from the RIGHT edge:
//     PopIn:  MoveToX(0, 600, OutQuint)  + content FadeTo(1, 300, OutQuint)
//     PopOut: MoveToX(320, 600, OutQuint) + content FadeTo(0, 300, OutQuint) -> markAllRead()
//   Background4 (#302e38); section padding top 10 bottom 5 left/right 20; header row:
//     title BOLD 16 uppercase + count Yellow bold, ClearAllButton "CLEAR ALL" on the right, margin bottom 5
//   blocking overlay -> dim: OsuGame.cs updateBlockingOverlayFade Gray(0.5f) 500 OutQuint
PanelWindow {
    id: win
    property var st

    readonly property bool open: st ? st.notificationsOpen : false
    property bool shown: false

    visible: shown
    anchors { top: true; left: true; right: true; bottom: true }
    margins.top: T.barPx
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    OsuAnim { id: slide; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: fade; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: dim; curve: E.outQuint; from: 0; to: 0 }

    onOpenChanged: {
        if (open) {
            hideTimer.stop()
            shown = true
            slide.run(1, 600, E.outQuint)
            fade.run(1, 300, E.outQuint)
            dim.run(0.5, 500, E.outQuint)
        } else if (shown) {
            slide.run(0, 600, E.outQuint)
            fade.run(0, 300, E.outQuint)
            dim.run(0, 500, E.outQuint)
            hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 640; onTriggered: win.shown = false }

    Item {
        id: root
        width: win.width / T.uiScale
        height: win.height / T.uiScale
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: dim.value
        }
        MouseArea {
            anchors.fill: parent
            onClicked: if (win.st) win.st.toggleOverlay("notifications")
        }

        Rectangle {
            id: panel
            x: root.width - 320 * slide.value
            width: 320
            height: root.height
            color: "#302e38"                       // Background4 (Purple)

            opacity: fade.value
            transform: Translate { y: (1 - slide.value) * 0 }  // vertical position is pinned; motion is horizontal

            Flickable {
                anchors.fill: parent
                contentHeight: col.implicitHeight + 15
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: col
                    x: 20
                    y: 10
                    width: 280
                    spacing: 0

                    // section header (NotificationSection)
                    Item {
                        width: parent.width
                        height: 22 + 5
                        visible: win.st ? win.st.notes.length > 0 : false

                        Text {
                            id: secTitle
                            x: 0; y: 0
                            text: "NOTIFICATIONS"    // AccountsStrings.NotificationsTitle, uppercase
                            color: "#ffffff"
                            font.family: win.st ? win.st.font : T.defaultFont
                            font.pixelSize: 16
                            font.bold: true
                        }
                        Text {
                            x: secTitle.implicitWidth + 5
                            anchors.baseline: secTitle.baseline
                            text: win.st ? ("" + win.st.notes.length) : "0"
                            color: "#ffcc22"         // OsuColour.Yellow
                            font.family: win.st ? win.st.font : T.defaultFont
                            font.pixelSize: 16
                            font.bold: true
                        }
                        Text {
                            id: clearAll
                            anchors.right: parent.right
                            anchors.baseline: secTitle.baseline
                            text: "CLEAR ALL"        // NotificationsStrings.ClearAll, uppercase
                            color: clearMouse.containsMouse ? "#ffcc22" : "#ffffff"
                            font.family: win.st ? win.st.font : T.defaultFont
                            font.pixelSize: 16
                            MouseArea {
                                id: clearMouse
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                onClicked: if (win.st) win.st.clearAllNotes()
                            }
                        }
                    }

                    Repeater {
                        model: win.st ? win.st.notes : []
                        delegate: Item {
                            required property var modelData
                            width: 280
                            height: card.height + 6
                            NotificationCard {
                                id: card
                                y: 3
                                width: 280
                                st: win.st
                                entry: modelData
                            }
                        }
                    }
                }
            }
        }
    }
}
