import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import "../Theme/Meow.js" as M
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Top bar, re-skinned with the Meow Linux design tokens (DESIGN.md): ink strip with a hairline
// bottom border, mono-ish muted icons that turn pink when active; layout still follows the
// old osu! toolbar structure (settings/home, 4 workspace tabs, quick actions right, music, user, clock, bell).
//   HEIGHT = 40 (scaled by T.uiScale so it matches the in-game 40 px toolbar at osu! UI scale);
//   background OsuColour.Gray(0.1f) = #191919;
//   left cluster: settings + home buttons (56 each);
//   then the workspace strip: plain numbered pills (1 2 3 ...) taken from Hyprland's workspaces
//        (1..4 when no compositor is connected), active = accent text + 16x2 underline pill,
//        hover = surface plate, click focuses, wheel cycles;
//   right cluster: system stats (battery if present, RAM, CPU, GPU temp, VRAM), music (volume bar,
//        opens NowPlaying), user (name + 32px avatar tile), clock (analog + HH:mm:ss),
//        notifications (drawer toggle, badge = unread count).
PanelWindow {
    id: bar
    property var st

    anchors { top: true; left: true; right: true }
    implicitHeight: T.barPx
    exclusiveZone: T.barPx
    color: MeowColors.bg
    WlrLayershell.layer: (bar.st && bar.st.barLayer === "overlay") ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "meow-lazer-bar"

    // Pipewire node properties (volume / muted) are only observed while the node is tracked
    PwObjectTracker {
        objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }

    // ---- workspaces ----------------------------------------------------------
    property int localWorkspace: 1
    readonly property bool hyprActive: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace !== undefined
    // workspaces come from the helper (Hyprland); 1..4 otherwise. Switching: State.switchWorkspace
    // (hyprctl / niri msg / swaymsg), local highlight when there is no compositor.
    readonly property var workspaceIds: (bar.st && bar.st.compositor !== "none" && bar.st.wsIds.length > 0) ? bar.st.wsIds : [1, 2, 3, 4]
    readonly property int activeWs: (bar.st && bar.st.compositor !== "none") ? bar.st.activeWs : bar.localWorkspace
    function selectWorkspace(id) {
        localWorkspace = id
        if (bar.st) bar.st.switchWorkspace(id)
        else if (hyprActive) Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })")
    }
    function scrollWorkspace(dir) {
        if (bar.st && bar.st.compositor !== "none") { bar.st.cycleWorkspace(dir); return }
        if (bar.st) { bar.localWorkspace = bar.st.activeWs; bar.st.cycleWorkspace(dir); return }
        var ids = bar.workspaceIds
        var i = Math.max(0, ids.indexOf(bar.localWorkspace))
        bar.localWorkspace = ids[(i + dir + ids.length) % ids.length]
    }

    // The bar is laid out in osu!'s 40 px coordinate space, then scaled up by T.uiScale
    // (same as osu! UI scale) so every offset matches the game 1:1.
    Item {
        id: screen
        width: bar.width / T.uiScale
        height: T.barHeight
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }

        // hairline bottom border of the bar
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: MeowColors.border
        }

        // Toolbar hover: the barrier gradient (BarGradient.qml) shows while the pointer is anywhere
        // over the toolbar. HoverHandler is used instead of a MouseArea: child MouseAreas with
        // hoverEnabled would take over the hover and hide the gradient when touching a button.
        HoverHandler {
            id: barHover
            onHoveredChanged: if (bar.st) bar.st.barHovered = barHover.hovered
        }

        // Scroll over the music toolbar button adjusts the master volume (ToolbarMusicButton.OnScroll);
        // it has to work anywhere over the whole button, not just on the 3 px volume strip.
        WheelHandler {
            id: barWheel
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: function (event) {
                if (event.angleDelta.y === 0) return
                // handler point (not event.point: the wheel event object has no point in Qt 6)
                var p = barWheel.point.position
                var lp = musicButton.mapFromItem(screen, p.x, p.y)
                if (lp.x < 0 || lp.y < 0 || lp.x > musicButton.width || lp.y > musicButton.height) return
                if (bar.st) bar.st.adjustMasterVolume(event.angleDelta.y / 120)
                expandAnim.run(6, 500, E.outQuint)
                expandTimer.restart()
                event.accepted = true
            }
        }

        // ---- left buttons: 56 + 56 -----------------------------------------
        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            ToolbarButton {
                st: bar.st
                width: 56
                glyph: "\u{f08bb}"
                toggled: bar.st ? bar.st.settingsOpen : false
                tooltipMain: "settings"
                tooltipSub: "change the way osu! behaves"
                onClicked: if (bar.st) bar.st.toggleOverlay("settings")
            }
            ToolbarButton {
                st: bar.st
                width: 56
                glyph: "\u{f06a1}"
                tooltipMain: "home"
                tooltipSub: "return to the main menu"
                onClicked: if (bar.st) bar.st.openLauncher()
            }
        }

        // ---- workspaces --------------------------------------------------------
        Item {
            id: workspaceBar
            x: 112
            y: 0
            width: wsRow.width + 16
            height: T.barHeight

            Row {
                id: wsRow
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Repeater {
                    model: bar.workspaceIds
                    delegate: Item {
                        id: wsItem
                        required property var modelData
                        readonly property bool active: bar.activeWs === modelData
                        width: 26
                        height: 34

                        // hover plate
                        Rectangle {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            radius: 10
                            color: MeowColors.surface2
                            opacity: wsMouse.containsMouse ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                        }
                        // the dot: filled accent when active, small mute ring otherwise, spring size change
                        Rectangle {
                            anchors.centerIn: parent
                            width: wsItem.active ? 9 : 6
                            height: width
                            radius: width / 2
                            color: wsItem.active ? MeowColors.accent : MeowColors.muted
                            opacity: wsItem.active ? 1 : (wsMouse.containsMouse ? 0.9 : 0.45)
                            Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                            Behavior on opacity { NumberAnimation { duration: 180 } }
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }
                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.selectWorkspace(wsItem.modelData)
                        }
                    }
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: function (event) {
                    if (event.angleDelta.y === 0) return
                    bar.scrollWorkspace(event.angleDelta.y > 0 ? -1 : 1)
                    event.accepted = true
                }
            }
        }

        // ---- right cluster --------------------------------------------------
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            // system tray (StatusNotifierItem): 5 px padding either side, centred vertically
            Item {
                id: trayWrap
                width: trayItem.width + 20
                height: 24
                y: Math.round((parent.height - height) / 2)
                Tray {
                    id: trayItem
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    st: bar.st
                    win: bar
                }
            }

            // system counters: RAM, CPU, GPU temp, VRAM, battery (laptops)
            SystemStats {
                id: sysStats
                visible: bar.st ? bar.st.showStats : true
                st: bar.st
            }

            // ToolbarMusicButton: ButtonContent auto width; Flow.Padding horizontal = HEIGHT/4 = 10;
            //   icon 20 + volumeDisplay 3x20 with Margin left 7.5 right 2.5;
            //   volumeDisplay fill height = global volume (ToolbarMusicButton.cs).
            ToolbarButton {
                id: musicButton
                st: bar.st
                width: 10 + 20 + 7.5 + 3 + 2.5 + 10
                tooltipRight: true
                tooltipMain: "now playing"
                tooltipSub: "manage the currently playing track"
                toggled: bar.st ? bar.st.playerOpen : false
                onClicked: if (bar.st) bar.st.toggleOverlay("player")

                Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u{f075a}"
                    color: MeowColors.text
                    font.family: T.iconFamily
                    font.pixelSize: T.iconSize
                }
                // volumeDisplay: CircularContainer 3x20 (Margin left 7.5 right 2.5);
                // volumeBar: ResizeHeightTo(volume, 200, OutQuint) on change;
                // expandVolumeBarTemporarily: ResizeWidthTo(6, 500, OutQuint), back to 3 after 1000 ms.
                Item {
                    id: volumeDisplay
                    x: 10 + 20 + 7.5
                    y: (T.barHeight - 20) / 2
                    width: expandAnim.value
                    height: 20

                    readonly property real vol: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio
                        ? Math.max(0, Math.min(1, Pipewire.defaultAudioSink.audio.volume)) : 0
                    onVolChanged: fillAnim.run(vol, 200, E.outQuint)

                    OsuAnim { id: fillAnim; curve: E.outQuint; from: 0; to: 0 }
                    OsuAnim { id: expandAnim; curve: E.outQuint; from: 3; to: 3 }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: MeowColors.border
                    }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: parent.height * fillAnim.value
                        radius: width / 2
                        color: MeowColors.accentFill
                    }
                    Component.onCompleted: fillAnim.jump(vol)

                }
            }

            // user widget: optional prefix + name + round avatar; clicking opens the session menu
            ToolbarButton {
                id: userButton
                st: bar.st
                readonly property real prefixW: prefixText.visible ? prefixText.implicitWidth + 3 : 0
                width: 20 + prefixW + userName.implicitWidth + 5 + 32 + 20
                toggled: bar.st ? bar.st.userMenuOpen : false
                onClicked: {
                    if (!bar.st) return
                    var p = userButton.mapToItem(null, userButton.width, 0)
                    bar.st.userMenuRight = Math.round(bar.width - p.x)
                    bar.st.userMenuOpen = !bar.st.userMenuOpen
                }

                Text {
                    id: prefixText
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text !== ""
                    text: bar.st ? bar.st.userPrefix : ""
                    color: MeowColors.muted
                    font.family: bar.st ? bar.st.font : T.defaultFont
                    font.pixelSize: 16
                }
                Text {
                    id: userName
                    x: 20 + userButton.prefixW
                    anchors.verticalCenter: parent.verticalCenter
                    text: bar.st ? bar.st.userName : ""
                    color: MeowColors.text
                    font.family: bar.st ? bar.st.font : T.defaultFont
                    font.pixelSize: 16
                }
                Rectangle {
                    id: avatarTile
                    x: 20 + userButton.prefixW + userName.implicitWidth + 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    radius: M.radiusXs
                    color: MeowColors.surface2
                    border.width: 1
                    border.color: MeowColors.border
                    readonly property bool hasAvatar: bar.st ? bar.st.avatar !== "" : false
                    visible: !hasAvatar
                    Text {
                        anchors.centerIn: parent
                        text: "\u{f0013}"
                        color: MeowColors.muted
                        font.family: T.iconFamily
                        font.pixelSize: 20
                    }
                }
                Item {
                    visible: bar.st ? bar.st.avatar !== "" : false
                    x: 20 + userButton.prefixW + userName.implicitWidth + 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32

                    RoundImage {
                        anchors.fill: parent
                        src: bar.st && bar.st.avatar !== "" ? "file://" + bar.st.avatar : ""
                        sourceSize: 64
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: MeowColors.border
                    }
                }
            }

            // ToolbarClock: Container Padding 3 -> hover bg; FillFlow Spacing 5, Padding 10:
            //   AnalogClockDisplay (22) + DigitalClockDisplay (realTime "HH:mm:ss" 16 px, ls -1.5)
            ToolbarButton {
                id: clockButton
                st: bar.st
                hoverInMs: 200
                hoverOutMs: 200
                // fixed width: sized for the widest time string so ticking digits never move the toolbar
                readonly property var timePattern: bar.st && !bar.st.clockSeconds ? "HH:mm" : "HH:mm:ss"
                width: 3 + 10 + 22 + 5 + clockMeasure.implicitWidth + 10 + 3

                Row {
                    x: 3 + 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5

                    AnalogClock {
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // realTime: OsuFont.Default.With(fixedWidth: true) in lazer (tabular digits).
                    // Width is pinned to the widest "88:88:88" and the text is centred in it.
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: clockMeasure.implicitWidth
                        height: realTime.implicitHeight

                        Text {
                            id: clockMeasure
                            visible: false
                            text: bar.st && !bar.st.clockSeconds ? "88:88" : "88:88:88"
                            font.family: bar.st ? bar.st.font : T.defaultFont
                            font.pixelSize: 16
                            font.letterSpacing: -1.5
                        }
                        Text {
                            id: realTime
                            anchors.centerIn: parent
                            text: Qt.formatDateTime(tick.date, clockButton.timePattern)
                            color: MeowColors.text
                            font.family: bar.st ? bar.st.font : T.defaultFont
                            font.pixelSize: 16
                            font.letterSpacing: -1.5
                        }
                    }
                }
            }

            // ToolbarNotificationButton: bell + CountCircle (Height 16, Origin Centre,
            //   Position (0.7, 0.25) of the button, Color4.Red, text 14 Bold white, Padding 5);
            //   FadeIn 200 OutQuint when the unread count goes from 0, FadeOut when it returns to 0.
            ToolbarButton {
                id: notificationButton
                st: bar.st
                width: 40
                tooltipRight: true
                glyph: "\u{f009c}"
                tooltipMain: "notifications"
                tooltipSub: "waiting for 'ya"
                toggled: bar.st ? bar.st.notificationsOpen : false
                onClicked: if (bar.st) bar.st.toggleOverlay("notifications")

                OsuAnim { id: badgeAnim; curve: E.outQuint; to: 0; from: 0 }
                Connections {
                    target: bar.st ? bar.st : null
                    function onUnreadChanged() {
                        badgeAnim.run(bar.st.unread > 0 ? 1 : 0, 200, E.outQuint)
                    }
                }
                Rectangle {
                    visible: opacity > 0
                    opacity: badgeAnim.value
                    x: 0.7 * 40 - width / 2
                    y: 0.25 * T.barHeight - height / 2
                    height: 16
                    width: badgeText.implicitWidth + 10
                    radius: height / 2
                    color: MeowColors.accentFill
                    Text {
                        id: badgeText
                        anchors.centerIn: parent
                        y: -1
                        text: bar.st ? String(bar.st.unread) : "0"
                        color: MeowColors.onFill
                        font.family: bar.st ? bar.st.font : T.defaultFont
                        font.pixelSize: 14
                        font.bold: true
                    }
                }
            }
        }
    }

    Timer {
        id: expandTimer
        interval: 1000
        onTriggered: expandAnim.run(3, 500, E.outQuint)
    }

    SystemClock {
        id: tick
        precision: SystemClock.Seconds
    }
}
