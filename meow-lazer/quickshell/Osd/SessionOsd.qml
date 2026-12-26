import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Session action OSD: a big centred plate in the shell look (ink plate, hairline border, accent
// icon, mono uppercase label). State.startSession(kind) shows it for a moment and only then
// runs the action (lock / log out), so the menu does not feel like a blind click.
PanelWindow {
    id: so
    property var st

    readonly property bool open: st ? st.sessionOsd !== "" : false
    readonly property string kind: st ? st.sessionOsd : ""
    property bool shown: false

    visible: shown
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-session-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { width: 0; height: 0 }

    OsuAnim { id: fade; curve: M.easeStd; from: 0; to: 0 }
    OsuAnim { id: pop; curve: M.easeEmph; from: 0; to: 0 }
    Timer { id: hideLater; interval: 200; onTriggered: so.shown = false }

    onOpenChanged: {
        if (open) {
            hideLater.stop()
            shown = true
            fade.run(1, 180, M.easeStd)
            pop.run(1, 320, M.easeEmph)
        } else if (shown) {
            fade.run(0, 160, M.easeStd)
            pop.run(0, 160, E.outQuad)
            hideLater.restart()
        }
    }

    Item {
        id: root
        width: so.width / T.uiScale
        height: so.height / T.uiScale
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: fade.value * 0.55
        }

        Rectangle {
            id: plate
            width: 340
            height: 168
            x: Math.round((root.width - width) / 2)
            y: Math.round((root.height - height) / 2) - 30 + (1 - pop.value) * 14
            radius: M.radiusL
            color: MeowColors.bg
            border.width: 1
            border.color: MeowColors.border
            opacity: pop.value

            // soft accent glow behind the icon
            Rectangle {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -26
                width: 96
                height: 96
                radius: 48
                color: MeowColors.accentFill
                opacity: 0.16
                layer.enabled: true
                layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 36; autoPaddingEnabled: true }
            }

            Text {
                id: icon
                anchors.horizontalCenter: parent.horizontalCenter
                y: 24
                text: so.kind === "logout" ? "\uf2f5" : "\uf023"
                color: MeowColors.accent
                font.family: T.iconFamily
                font.pixelSize: 54
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 104
                text: so.kind === "logout" ? "LOG OUT" : "LOCK SESSION"
                color: MeowColors.text
                font.family: M.fontMono
                font.pixelSize: 13
                font.letterSpacing: 3
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 130
                text: so.kind === "logout" ? "ending the session" : "locking the screen"
                color: MeowColors.muted
                font.family: M.fontMono
                font.pixelSize: 10
            }
        }
    }
}
