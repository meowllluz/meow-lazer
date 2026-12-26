import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme"

// Hot corner: a tiny overlay surface in a screen corner that opens a panel on hover.
// Works on any wlr-layer-shell compositor (no compositor IPC needed); off by default
// (settings -> shell -> hot corners). corner: "top-left" -> settings, "top-right" -> notifications.
PanelWindow {
    id: hc
    property var st
    property string corner: "top-left"

    readonly property bool active: st ? st.hotCorners : false

    anchors { top: true; left: corner === "top-left"; right: corner === "top-right" }
    implicitWidth: 7
    implicitHeight: 7
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-hotcorner-" + corner
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    visible: active

    HoverHandler {
        onHoveredChanged: {
            if (!hovered || !hc.active || !hc.st) return
            if (hc.corner === "top-left") hc.st.settingsOpen = true
            else hc.st.notificationsOpen = true
        }
    }
    MouseArea { anchors.fill: parent }
}
