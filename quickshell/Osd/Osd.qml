import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "../Theme/Meow.js" as M
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Volume OSD - left edge of the screen, full height, auto width, Meow Linux design:
//   backdrop: 300 px wide gradient of the ink colour, transparent to the right
//   meters: master (140) in pink accent + one 100 px meter per pipewire audio stream (warm paper)
//   labels: mono lowercase, master is just "master"
//   fades in/out, stays while hovered, hides 1 s after the last volume change; any volume change
//   (volume keys / wpctl / an app) shows it again
PanelWindow {
    id: osd
    property var st

    readonly property bool open: st ? st.osdVisible : false
    property bool shown: false

    visible: shown && !layoutMode
    anchors { left: true; top: true; bottom: true }
    // AutoSize X: the window fits the widest meter label (never narrower than the 300 px background box)
    readonly property bool brightnessMode: st ? st.osdKind === "brightness" : false
    readonly property bool layoutMode: st ? st.osdKind === "layout" : false
    readonly property real contentWidth: layoutMode
        ? 24 + layoutPlate.width + 24
        : (brightnessMode ? 14 + brightMeter.width + 16 : 14 + col.implicitWidth + 16)
    implicitWidth: Math.round(Math.max(300, contentWidth) * T.uiScale)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-volume"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // pipewire playback streams (apps that are producing sound). Node properties (isStream,
    // audio, description) only exist once the node is bound, so every node is tracked here -
    // otherwise only the nodes tracked by somebody else would show up.
    readonly property var streamNodes: {
        var out = []
        var vals = Pipewire.nodes.values
        for (var i = 0; i < vals.length; i++) {
            var n = vals[i]
            // note: PwNode.isSink is true for playback streams too, so the media class is the
            // reliable filter (Stream/Output/Audio = an app playing sound)
            var mc = ""
            try { mc = n.properties ? n.properties["media.class"] : "" } catch (e) {}
            if (n.ready && n.audio && mc === "Stream/Output/Audio") out.push(n)
        }
        out.sort(function (a, b) { return a.id - b.id })
        return out
    }

    PwObjectTracker {
        objects: {
            var a = Pipewire.nodes.values.slice()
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
            width: 320
            height: root.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#e614110f" }   // ink, nearly opaque
                GradientStop { position: 1.0; color: "#0014110f" }
            }
        }

        Rectangle {
            id: layoutPlate
            visible: osd.layoutMode
            x: 24
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(132, layoutText.implicitWidth + 56)
            height: 132
            radius: M.radiusM
            color: MeowColors.surface
            border.width: 1
            border.color: MeowColors.border
            Text {
                id: layoutText
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -8
                text: osd.st ? osd.st.layoutLabel : ""
                color: MeowColors.text
                font.family: T.defaultFont
                font.pixelSize: 52
                font.bold: true
            }
            Text {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                anchors.horizontalCenter: parent.horizontalCenter
                text: "layout"
                color: MeowColors.muted
                font.family: M.fontMono
                font.pixelSize: 11
                font.letterSpacing: 1.2
            }
        }

        BrightnessMeter {
            id: brightMeter
            visible: osd.brightnessMode
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            st: osd.st
        }

        Column {
            id: col
            visible: !osd.brightnessMode && !osd.layoutMode
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            VolumeMeter {
                st: osd.st
                nodeKey: "master"
                node: Pipewire.defaultAudioSink
                label: "master"
                circleSize: 140
                meterColour: MeowColors.accentFill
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
                    label: (modelData.description || modelData.name || modelData.nickname || "app").toLowerCase()
                    circleSize: 100
                    meterColour: MeowColors.text
                    selected: osd.st ? osd.st.osdSelected === ("node:" + modelData.id) : false
                }
            }
        }
    }
}
