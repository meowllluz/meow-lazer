import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/OsColors.js" as Os
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// Notifications drawer — same slide/fade curves as the settings overlay
// (SettingsPanel.cs: 600 OutQuint slide, 300 OutQuint fade). Content is a stub for now;
// the unread badge on the toolbar bell is wired to st.unread (stays empty until real
// notifications are implemented).
PanelWindow {
    id: win
    property var st
    readonly property bool open: st ? st.notificationsOpen : false
    property bool shown: false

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
    visible: shown
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-notifications-drawer"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors { top: true; left: true; right: true; bottom: true }
    margins.top: T.barPx

    OsuAnim { id: slide; curve: E.outQuint; to: 0; from: 0 }
    OsuAnim { id: fade; curve: E.outQuint; to: 0; from: 0 }
    // OsuGame.cs updateBlockingOverlayFade(): ScreenContainer.FadeColour(
    //     visibleBlockingOverlays.Any() ? OsuColour.Gray(0.5f) : White, 500, OutQuint)
    // Gray(0.5f) == black at 50% alpha; the screen behind a blocking overlay dims in 500 OutQuint.
    OsuAnim { id: dim; curve: E.outQuint; to: 0; from: 0 }
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: dim.value
    }
    Timer { id: hideTimer; interval: 640; onTriggered: win.shown = false }

    Item {
        width: win.width / T.uiScale
        height: win.height / T.uiScale
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }

        MouseArea {
            anchors.fill: parent
            onClicked: if (win.st) win.st.notificationsOpen = false
        }

        Rectangle {
            width: 400
            height: parent.height
            color: Os.ovBg4
            x: -400 * (1 - slide.value)
            opacity: fade.value

            Text {
                x: 20
                y: 20
                text: "notifications"
                color: "#ffffff"
                font.family: win.st ? win.st.font : T.defaultFont
                font.pixelSize: 32
                font.bold: true
            }
            Text {
                x: 22
                y: 64
                text: "waiting for 'ya"
                color: Os.ovForeground1
                font.family: win.st ? win.st.font : T.defaultFont
                font.pixelSize: 15
            }
            Text {
                x: 22
                y: 116
                text: "Nothing here yet."
                color: Os.ovLight3
                font.family: win.st ? win.st.font : T.defaultFont
                font.pixelSize: 16
            }
        }
    }
}
