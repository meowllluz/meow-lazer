import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Notifications"
import "../Theme"

// Right-hand overlay panel (320 wide, full height, slides in from the right edge):
//   header "Notifications" is always visible (+ count, + "clear all" when there is something to clear)
//   notifications list in the middle (new entries appended at the bottom)
//   control center in the footer: power / power mode / network / quick tiles
// Meow Linux design tokens: ink background, hairline borders, mono labels, pink accent.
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
    WlrLayershell.namespace: "meow-lazer-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: st && st.textFocus ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    OsuAnim { id: slide; curve: M.easeEmph; from: 0; to: 0 }
    OsuAnim { id: fade; curve: M.easeStd; from: 0; to: 0 }
    OsuAnim { id: dim; curve: M.easeStd; from: 0; to: 0 }

    onOpenChanged: {
        if (open) {
            hideTimer.stop()
            shown = true
            slide.run(1, 420, M.easeEmph)
            fade.run(1, 240, M.easeStd)
            dim.run(0.5, 320, M.easeStd)
        } else if (shown) {
            slide.run(0, 420, M.easeEmph)
            fade.run(0, 240, M.easeStd)
            dim.run(0, 320, M.easeStd)
            hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 440; onTriggered: win.shown = false }
    onShownChanged: if (win.st) win.st.ccPanel = ""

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
            color: MeowColors.bg
            opacity: fade.value

            // clicks anywhere on the panel body (labels, empty space, control center background)
            // must not fall through to the dim mouse area behind it and close the drawer
            MouseArea { anchors.fill: parent }

            Rectangle {
                anchors.left: parent.left
                width: 1
                height: parent.height
                color: MeowColors.border
            }

            // ---- header (always visible) ----
            Item {
                id: head
                x: 20
                y: 16
                width: 280
                height: 34

                Text {
                    id: secTitle
                    text: "Notifications"
                    color: MeowColors.text
                    font.family: M.fontSans
                    font.pixelSize: 20
                    font.bold: true
                    font.letterSpacing: -0.6
                }
                Text {
                    x: secTitle.implicitWidth + 8
                    anchors.baseline: secTitle.baseline
                    text: win.st ? ("" + win.st.notes.length) : "0"
                    color: MeowColors.accent
                    font.family: M.fontMono
                    font.pixelSize: 13
                    visible: win.st ? win.st.notes.length > 0 : false
                }
                Text {
                    id: clearAll
                    anchors.right: parent.right
                    anchors.baseline: secTitle.baseline
                    visible: win.st ? win.st.notes.length > 0 : false
                    text: "clear all"
                    color: clearMouse.containsMouse ? MeowColors.accent : MeowColors.muted
                    font.family: M.fontMono
                    font.pixelSize: 11
                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        onClicked: if (win.st) win.st.clearAllNotes()
                    }
                }
            }
            Rectangle {
                id: headLine
                x: 20
                y: head.y + head.height
                width: 280
                height: 1
                color: MeowColors.border
            }

            // ---- notes list ----
            Flickable {
                id: notesFlick
                anchors {
                    left: parent.left
                    right: parent.right
                    top: headLine.bottom
                    bottom: cc.top
                    leftMargin: 20
                    rightMargin: 20
                    topMargin: 10
                    bottomMargin: 10
                }
                contentHeight: col.implicitHeight
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: col
                    width: 280
                    spacing: 8

                    Text {
                        visible: !win.st || win.st.notes.length === 0
                        topPadding: 8
                        text: "nothing waiting"
                        color: MeowColors.muted
                        font.family: M.fontMono
                        font.pixelSize: 11
                    }

                    Repeater {
                        model: win.st ? win.st.notes : []
                        delegate: Item {
                            required property var modelData
                            width: 280
                            height: card.height
                            NotificationCard {
                                id: card
                                y: 0
                                width: 280
                                st: win.st
                                entry: modelData
                            }
                        }
                    }
                }
            }

            // ---- control center (footer) ----
            ControlCenter {
                id: cc
                x: 20
                width: 280
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 16
                maxHeight: panel.height - 92
                st: win.st
            }
            Rectangle {
                id: ccLine
                x: 20
                width: 280
                height: 1
                color: MeowColors.border
                anchors.bottom: cc.top
                anchors.bottomMargin: 12
            }
        }
    }
}
