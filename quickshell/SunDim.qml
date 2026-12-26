import QtQuick
import Quickshell
import Quickshell.Wayland
import "Theme/Meow.js" as M

// Brightness dim layer: there is no backlight device on this desktop, so brightness is a
// black veil over the whole output (top-most, input-transparent). 100% = no veil, 10% = heavy.
PanelWindow {
    id: dim
    property var st

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-dim"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { width: 0; height: 0 }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        readonly property bool active: dim.st ? dim.st.effectiveBrightnessBackend === "dim" : false
        opacity: active ? Math.max(0, Math.min(0.78, (100 - dim.st.brightness) / 100 * 0.86)) : 0
        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
}
