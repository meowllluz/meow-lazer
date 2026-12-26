import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "../Theme/OsColors.js" as Os
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// osu.Game/Overlays/VolumeOverlay.cs
//   VisibilityContainer, full height, AutoSize X, left anchored
//   Background: Box 300 wide, GradientHorizontal(Black.Opacity(0.75) -> Black.Opacity(0))
//   Flow: CentreLeft, Margin.Left 10, spacing (0, 10):
//     MasterVolumeMeter("MASTER VOLUME", 140, PinkDarker)
//     + one 100 px BlueDarker meter per application that is playing sound (pipewire streams)
//   FadeIn(100) / FadeOut(100); stays while hovered, hides 1000 ms after the last volume change
//   Show() focuses the master meter; scrolling over a meter selects and adjusts it
PanelWindow {
    id: osd
    property var st

    readonly property bool open: st ? st.osdVisible : false
    property bool shown: false

    visible: shown
    anchors { left: true; top: true; bottom: true }
    // AutoSize X: the window fits the widest meter label (never narrower than the 300 px background box)
    readonly property real contentWidth: 10 + col.implicitWidth + 4
    implicitWidth: Math.round(Math.max(300, contentWidth) * T.uiScale)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-volume"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // pipewire playback streams (the apps that are producing sound)
    readonly property var streamNodes: {
        var out = []
        var vals = Pipewire.nodes.values
        for (var i = 0; i < vals.length; i++) {
            var n = vals[i]
            if (n.isStream && !n.isSink && n.audio) out.push(n)
        }
        return out
    }

    PwObjectTracker {
        objects: {
            var a = osd.streamNodes.slice()
            if (Pipewire.defaultAudioSink) a.push(Pipewire.defaultAudioSink)
            return a
        }
    }

    OsuAnim { id: fade; curve: E.linear; from: 0; to: 0 }
    OsuAnim { id: slide; curve: E.outQuint; from: 0; to: 0 }

    onOpenChanged: {
        if (open) {
            hideLater.stop()
            shown = true
            fade.run(1, 100, E.linear)
            hideTimer.restart()
        } else if (shown) {
            fade.run(0, 100, E.linear)
            hideLater.restart()
        }
    }
    Timer { id: hideLater; interval: 130; onTriggered: osd.shown = false }
    Timer {
        id: hideTimer
        interval: 1000
        onTriggered: if (!hover.hovered && osd.st) osd.st.osdVisible = false
    }
    Connections {
        target: osd.st ? osd.st : null
        function onOsdPingNChanged() {
            if (osd.open) hideTimer.restart()
        }
    }

    Item {
        id: root
        width: osd.width / T.uiScale
        height: osd.height / T.uiScale
        opacity: fade.value
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }

        HoverHandler {
            id: hover
            onHoveredChanged: {
                if (hover.hovered) hideTimer.restart()
                else if (osd.st) osd.st.osdVisible = false
            }
        }

        Rectangle {
            width: 300
            height: root.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#bf000000" }   // Black.Opacity(0.75)
                GradientStop { position: 1.0; color: "#00000000" }
            }
        }

        Column {
            id: col
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            VolumeMeter {
                st: osd.st
                nodeKey: "master"
                node: Pipewire.defaultAudioSink
                label: "MASTER VOLUME"
                circleSize: 140
                meterColour: Os.pinkDarker
                isMaster: true
                selected: osd.st ? osd.st.osdSelected === "master" : false
            }

            Repeater {
                model: osd.streamNodes
                delegate: VolumeMeter {
                    required property var modelData
                    st: osd.st
                    nodeKey: "node:" + modelData.id
                    node: modelData
                    label: (modelData.description || modelData.name || modelData.nickname || "app").toUpperCase()
                    circleSize: 100
                    meterColour: Os.blueDarker
                    selected: osd.st ? osd.st.osdSelected === ("node:" + modelData.id) : false
                }
            }
        }
    }
}
