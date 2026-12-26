import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Theme"

// Wallpaper layer - one background-layer window per monitor, input-transparent.
// Motion is osu's ParallaxContainer (osu.Game/Graphics/Containers/ParallaxContainer.cs):
//   amount = 0.02, scale = 1 + |amount| (= 1.02, i.e. slightly zoomed in so the move never
//   shows an edge), offset = damped(mouse - centre) * half * amount with the 0.999 saturation
//   curve, cursor move smoothed 100 ms, scale 1000 ms OutQuint.
// Opening the notifications / settings panels also slides the wallpaper sideways
// (right panel -> left, left panel -> right) 500 ms.
PanelWindow {
    id: wp
    property var st

    anchors { top: true; left: true; right: true; bottom: true }
    color: MeowColors.bg
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { width: 0; height: 0 }

    readonly property string screenName: screen ? screen.name : ""
    readonly property bool motion: st ? st.wallpaperMotion === true : false
    readonly property string path: st ? st.wallpaperFor(screenName) : ""

    // osu ParallaxContainer: amount 0.02, Damp(0, 1, 0.999, |rel|) per axis
    function damp(rel) {
        var d = 1 - Math.pow(0.999, Math.abs(rel))
        return rel < 0 ? -d : d
    }
    readonly property real amount: 0.02
    readonly property real relX: st ? (st.cursorX - (screen ? screen.x : 0)) - wp.width / 2 : 0
    readonly property real relY: st ? (st.cursorY - (screen ? screen.y : 0)) - wp.height / 2 : 0
    property real parX: motion ? damp(relX) * wp.width / 2 * amount : 0
    property real parY: motion ? damp(relY) * wp.height / 2 * amount : 0
    Behavior on parX { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
    Behavior on parY { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

    // panels open -> the wallpaper slides to the opposite side
    property real sideX: 0
    readonly property real sideTarget: st
        ? ((st.notificationsOpen ? -0.5 : 0) + (st.settingsOpen ? 0.5 : 0)) * wp.width * 0.04
        : 0
    onSideTargetChanged: sideX = sideTarget
    Behavior on sideX { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

    Image {
        anchors.fill: parent
        source: wp.path !== "" ? "file://" + wp.path : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        scale: wp.motion ? 1 + wp.amount : 1.0
        Behavior on scale { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        transform: Translate { x: wp.parX + wp.sideX; y: wp.parY }
    }
}
