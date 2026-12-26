import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../Theme/Palette.js" as P
import "../Theme/Tokens.js" as T
import "../Components"

// osu!lazer toolbar as the top bar: HEIGHT = 40, 40x40 square buttons,
// logo on the left (OsuLogo), clock and status on the right.
PanelWindow {
    id: bar
    property var st

    anchors { top: true; left: true; right: true }
    implicitHeight: T.barHeight
    exclusiveZone: T.barHeight
    color: "transparent"
    WlrLayershell.namespace: "dots-bar"

    Rectangle {
        anchors.fill: parent
        color: P.surfaceContainerLowest
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ---- left: logo + workspaces ------------------------------------------
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 3
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        OsuLogo {
            st: bar.st
            size: 34
            onClicked: if (bar.st) bar.st.launcherOpen = !bar.st.launcherOpen
        }

        Row {
            spacing: 2
            visible: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace !== undefined
            Repeater {
                model: Hyprland.workspaces
                delegate: ToolbarButton {
                    required property var modelData
                    st: bar.st
                    label: modelData.name
                    active: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace !== undefined
                            && Hyprland.focusedWorkspace.id === modelData.id
                    onClicked: Hyprland.dispatch("workspace " + modelData.id)
                }
            }
        }
    }

    // ---- right: status ------------------------------------------------------
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        ToolbarButton {
            st: bar.st
            visible: Pipewire.defaultAudioSink !== null && Pipewire.defaultAudioSink !== undefined
            glyph: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio.muted
                   ? "\uf026" : "\uf028"
        }

        ToolbarButton {
            st: bar.st
            visible: UPower.displayDevice !== null && UPower.displayDevice !== undefined
                     && UPower.displayDevice.isPresent
            label: UPower.displayDevice && UPower.displayDevice.isPresent
                   ? Math.round(UPower.displayDevice.percentage * 100) + "%" : ""
        }

        Item {
            implicitWidth: clockText.implicitWidth + 22
            implicitHeight: T.barHeight
            Text {
                id: clockText
                anchors.centerIn: parent
                text: Qt.formatDateTime(clock.date, "HH:mm")
                font.family: bar.st ? bar.st.font : T.defaultFont
                font.pixelSize: 15
                font.bold: true
                color: P.onSurface
            }
        }

        ToolbarButton {
            st: bar.st
            glyph: "\uf013"   // cog
            active: bar.st ? bar.st.settingsOpen : false
            onClicked: if (bar.st) bar.st.settingsOpen = !bar.st.settingsOpen
        }
    }
}
