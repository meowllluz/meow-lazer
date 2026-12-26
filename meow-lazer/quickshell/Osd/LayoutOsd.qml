import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Compact keyboard-layout hint: a small plate at the top centre, right under the bar.
// Shown while the OSD is in layout mode (State.showLayoutOsd); the auto-hide timer lives in State
// and Osd.qml, like the volume/brightness OSDs.
PanelWindow {
    id: lo
    property var st

    readonly property bool layoutOn: st ? (st.osdKind === "layout" && st.osdVisible) : false
    readonly property string label: st ? st.layoutLabel : ""
    property bool shown: false

    anchors { top: true; left: true }
    margins.top: T.barPx + 12
    implicitWidth: Math.ceil((plate.width) * 1.0)
    implicitHeight: 56
    margins.left: Math.round(((lo.screen ? lo.screen.width : 1920) - lo.implicitWidth) / 2)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "«redacted:secret-source»-lazer-layout-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    visible: shown || layoutOn

    OsuAnim { id: anim; curve: E.outQuint; from: 0; to: 0 }
    Timer { id: hideLater; interval: 220; onTriggered: if (!lo.layoutOn) lo.shown = false }

    Connections {
        target: lo.st
        function onOsdVisibleChanged() {
            if (lo.st.osdVisible && lo.st.osdKind === "layout") {
                lo.shown = true
                anim.run(1, 180, E.outQuint)
            } else if (lo.shown) {
                anim.run(0, 180, E.outQuint)
                hideLater.restart()
            }
        }
        function onLayoutLabelChanged() { lo.shown = lo.layoutOn }
    }

    Rectangle {
        id: plate
        readonly property real tw: codeText.implicitWidth
        width: Math.max(76, tw + 40)
        height: 46
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        y: 4 - 8 * (1 - anim.value)
        opacity: anim.value
        radius: M.radiusXs
        color: MeowColors.bg
        border.width: 1
        border.color: MeowColors.border

        Text {
            id: codeText
            anchors.centerIn: parent
            text: lo.label !== "" ? lo.label.toUpperCase() : ""
            color: MeowColors.accent
            font.family: M.fontMono
            font.pixelSize: 20
            font.bold: true
            font.letterSpacing: 4
        }
    }
}
