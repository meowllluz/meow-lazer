import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Session dropdown under the user widget in the bar: lock session / log out.
// Closes when the pointer leaves it or after an action.
PanelWindow {
    id: menu
    property var st

    readonly property bool open: st ? st.userMenuOpen : false
    property bool shown: false

    anchors { top: true; right: true }
    margins.top: T.barPx - 2
    margins.right: st ? Math.max(0, st.userMenuRight) : 0
    implicitWidth: 220
    implicitHeight: box.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-user-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    visible: shown

    OsuAnim { id: anim; curve: M.easeEmph; from: 0; to: 0 }
    onOpenChanged: {
        if (open) {
            hideTimer.stop()
            shown = true
            anim.run(1, 220, M.easeEmph)
        } else if (shown) {
            anim.run(0, 160, E.outQuad)
            hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 190; onTriggered: menu.shown = false }
    Timer { id: closeTimer; interval: 320; onTriggered: if (menu.st) menu.st.userMenuOpen = false }

    Rectangle {
        id: box
        width: parent.width
        height: col.implicitHeight + 16
        opacity: anim.value
        transform: Translate { y: -8 * (1 - anim.value) }
        radius: M.radiusM
        color: MeowColors.bg
        border.width: 1
        border.color: MeowColors.border

        // leave grace: the pointer may cross the bar edge on the way down from the widget
        HoverHandler {
            id: boxHover
            onHoveredChanged: {
                if (hovered) menu.closeTimer.stop()
                else menu.closeTimer.restart()
            }
        }

        Column {
            id: col
            x: 6
            y: 8
            width: parent.width - 16
            spacing: 2

            Repeater {
                model: [
                    { g: "\uf023", label: "lock session" },
                    { g: "\uf2f5", label: "log out" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    width: col.width
                    height: 46
                    radius: M.radiusXs
                    color: mma.containsMouse ? MeowColors.surface2 : "transparent"
                    Behavior on color { ColorAnimation { duration: 130 } }
                    Text {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.g
                        color: mma.containsMouse ? MeowColors.accent : MeowColors.muted
                        font.family: T.iconFamily
                        font.pixelSize: 16
                    }
                    Text {
                        x: 44
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: mma.containsMouse ? MeowColors.accent : MeowColors.text
                        font.family: M.fontSans
                        font.pixelSize: 16
                    }
                    MouseArea {
                        id: mma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (menu.st) menu.st.userMenuOpen = false
                            if (menu.st) {
                                if (modelData.label === "lock session") menu.st.lockScreen()
                                else menu.st.startSession("logout")
                            }
                        }
                    }
                }
            }
        }
    }
}
