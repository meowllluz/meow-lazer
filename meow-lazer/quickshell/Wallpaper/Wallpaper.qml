import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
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
    WlrLayershell.namespace: "meow-lazer-wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { width: 0; height: 0 }

    readonly property string screenName: screen ? screen.name : ""
    // paused while a fullscreen/maximized window is active (st.fullscreenActive, from the
    // Hyprland state helper); the cursor feed is Hyprland-only, elsewhere the wall is still
    readonly property bool motion: st ? (st.wallpaperMotion === true && !st.fullscreenActive) : false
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

    // ---- switching animation: the new wallpaper flies in over the old one from a random side ----
    // cur = committed wallpaper shown in the base image, pend = the incoming one on the overlay.
    // Any switch that arrives mid-animation first commits the running one, so the state can
    // never get stuck between two images (that was the flicker/black screen bug).
    property string cur: ""
    property string pend: ""
    property bool animating: false
    property real dirX: 1
    property real dirY: 0
    OsuAnim { id: slideIn; curve: M.easeEmph; from: 1; to: 1 }

    function finishSwitch() {
        doneTimer.stop()
        if (wp.pend !== "") wp.cur = wp.pend
        wp.pend = ""
        wp.animating = false
    }
    function startSwitch() {
        if (path === "") return
        if (wp.animating) finishSwitch()
        if (wp.cur === path) return
        var animate = st ? st.wallAnim !== false : true
        if (wp.cur === "" || !animate) { wp.cur = path; return }
        wp.pend = path
        var sides = [[-1, 0], [1, 0], [0, -1], [0, 1]]
        var s = sides[Math.floor(Math.random() * sides.length)]
        wp.dirX = s[0]
        wp.dirY = s[1]
        wp.animating = true
        slideIn.jump(0)
        slideIn.run(1, 520, M.easeEmph)
        doneTimer.restart()
    }
    onPathChanged: startSwitch()
    Component.onCompleted: startSwitch()
    Timer { id: doneTimer; interval: 540; onTriggered: wp.finishSwitch() }

    // committed wallpaper underneath (synchronous: the overlay already cached the new file, so
    // swapping the base after the slide never blanks or flickers)
    Image {
        anchors.fill: parent
        source: wp.cur !== "" ? "file://" + wp.cur : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: true
        scale: wp.motion ? 1 + wp.amount : 1.0
        Behavior on scale { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        transform: Translate { x: wp.parX + wp.sideX; y: wp.parY }
    }
    // incoming wallpaper on top, sliding in from the chosen side
    Image {
        id: overlay
        anchors.fill: parent
        visible: wp.animating && wp.pend !== ""
        source: wp.pend !== "" ? "file://" + wp.pend : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        scale: wp.motion ? 1 + wp.amount : 1.0
        Behavior on scale { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        transform: Translate {
            x: wp.parX + wp.sideX + wp.dirX * overlay.width * (1 - slideIn.value)
            y: wp.parY + wp.dirY * overlay.height * (1 - slideIn.value)
        }
    }
}
