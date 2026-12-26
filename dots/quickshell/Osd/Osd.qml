import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "../Theme/Palette.js" as P
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// OSD: bottom-centre pill that pops up on volume/mute changes.
// Pop-in: FadeIn 100 OutQuint + scale 0.6 -> 1 over 500 OutQuint (LoadingSpinner/WaveOverlay timings).
PanelWindow {
    id: osd
    property var st

    visible: st.osdVisible
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors { bottom: true; left: true; right: true }
    margins {
        bottom: 72
        left: Math.max(0, Math.round((screen.width - 300) / 2))
        right: Math.max(0, Math.round((screen.width - 300) / 2))
    }
    implicitHeight: 56

    OsuAnim { id: pop; curve: E.outQuint; from: 1; to: 1 }

    Timer {
        id: hideTimer
        interval: 1400
        onTriggered: osd.st.osdVisible = false
    }

    function show() {
        st.osdValue = Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio.volume : 0
        st.osdVisible = true
        pop.jump(0.6)
        pop.run(1, 500, E.outQuint)
        hideTimer.restart()
    }

    Connections {
        target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
        function onVolumeChanged() { osd.show() }
        function onMutedChanged() { osd.show() }
    }

    Rectangle {
        anchors.fill: parent
        radius: T.radiusCard
        color: P.surfaceContainerHigh
        border.width: 1
        border.color: P.outlineVariant
        scale: pop.value
        opacity: osd.visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 100; easing.type: Easing.OutQuint } }

        Text {
            id: glyph
            anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
            text: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio.muted ? "\uf026" : "\uf028"
            color: P.onSurface
            font.family: T.iconFamily
            font.pixelSize: 20
        }
        Text {
            id: pct
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            text: Math.round(st.osdValue * 100) + "%"
            color: P.onSurface
            font.family: st ? st.font : T.defaultFont
            font.pixelSize: 15
            font.bold: true
        }
        // ProgressBar: 4px fill, FillColour Blue, background Black 0.7
        Rectangle {
            anchors { left: glyph.right; right: pct.left; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 14 }
            height: 4
            radius: 2
            color: P.a("#000000", 0.5)
            Rectangle {
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                width: parent.width * Math.max(0, Math.min(1, st.osdValue))
                radius: 2
                color: P.osuBlue
            }
        }
    }

}
