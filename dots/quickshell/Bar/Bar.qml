import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import "../Theme/Meow.js" as M
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// Top bar, re-skinned with the Meow Linux design tokens (DESIGN.md): ink strip with a hairline
// bottom border, mono-ish muted icons that turn pink when active; layout still follows the
// old osu! toolbar structure (settings/home, 4 workspace tabs, quick actions right, music, user, clock, bell).
//   HEIGHT = 40 (scaled by T.uiScale so it matches the in-game 40 px toolbar at osu! UI scale);
//   background OsuColour.Gray(0.1f) = #191919;
//   left cluster: ToolbarSettingsButton + ToolbarHomeButton (ButtonContent.Width *= 1.4 -> 56 each);
//   then ToolbarRulesetSelector: 4 tabs of 40, OpaqueBackground (Gray(30) + animated Triangles
//        Gray(40)/Gray(20)), ModeButtonLine = Circle 18x3 at the bottom (Y = -1), 500 OutElasticQuarter;
//        tabs are the clickable workspaces (Hyprland workspaces 1..4), wheel scroll switches workspace;
//   right cluster (FillFlow, anchored TopRight): news, changelog, wiki, rankings, beatmap listing,
//        chat, dashboard, music (with volume bar, opens NowPlaying), user (env USER + 32px avatar),
//        clock (analog + HH:mm:ss), notifications (opens the notifications drawer, badge = unread count).
PanelWindow {
    id: bar
    property var st

    anchors { top: true; left: true; right: true }
    implicitHeight: T.barPx
    exclusiveZone: T.barPx
    color: M.bg
    WlrLayershell.namespace: "dots-bar"

    // Pipewire node properties (volume / muted) are only observed while the node is tracked
    PwObjectTracker {
        objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }

    // ---- workspaces = the 4 ruleset tabs -----------------------------------
    property int localWorkspace: 0
    readonly property bool hyprActive: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace !== undefined
    readonly property int activeIndex: {
        if (hyprActive) {
            var id = Hyprland.focusedWorkspace.id
            return (id >= 1 && id <= 4) ? id - 1 : -1
        }
        return localWorkspace
    }
    function selectWorkspace(i) {
        localWorkspace = i
        // Hyprland 0.57 (Lua config): the old "workspace N" dispatcher does not exist anymore,
        // dispatchers are Lua values: hl.dsp.focus({ workspace = N })
        if (hyprActive) Hyprland.dispatch("hl.dsp.focus({ workspace = " + (i + 1) + " })")
    }
    function scrollWorkspace(dir) {
        if (hyprActive) Hyprland.dispatch("hl.dsp.focus({ workspace = \"e" + (dir > 0 ? "+1" : "-1") + "\" })")
        else localWorkspace = (localWorkspace + dir + 4) % 4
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
            color: M.border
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

        // ---- ruleset selector (4 x 40 = 160) --------------------------------
        Item {
            id: selector
            x: 112
            y: 0
            width: 160
            height: T.barHeight

            // OpaqueBackground: Box Gray(30) + animated Triangles (Triangles.cs)
            TrianglesBackground {
                anchors.fill: parent
                velocity: 1
                colourLight: M.surface2
                colourDark: M.bg
                baseColour: M.surface
            }

            Row {
                Repeater {
                    model: [
                        { kind: "osu" },
                        { kind: "taiko" },
                        { kind: "catch" },
                        { kind: "mania" }
                    ]
                    delegate: ToolbarButton {
                        id: rulesetButton
                        required property var modelData
                        required property int index
                        st: bar.st
                        width: 40
                        padBottom: 5              // RulesetButton: ButtonContent.Padding.Bottom = 5
                        active: bar.activeIndex === index
                        tooltipMain: String(index + 1)
                        tooltipSub: ""
                        onClicked: bar.selectWorkspace(index)

                        RulesetIcon {
                            anchors.centerIn: parent
                            kind: rulesetButton.modelData.kind
                            color: rulesetButton.active ? M.accent : M.muted
                        }
                    }
                }
            }

            // ToolbarRulesetSelector wraps the tabs in OsuScrollContainer(Direction.Horizontal)
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: function (event) {
                    if (event.angleDelta.y === 0) return
                    bar.scrollWorkspace(event.angleDelta.y > 0 ? -1 : 1)
                    event.accepted = true
                }
            }

            // ModeButtonLine: Container (40, 3) at BottomLeft Y = -1 with a Circle (18, 3) inside
            OsuAnim { id: lineX; curve: E.outElasticQuarter; to: 11; from: 11 }
            property bool linePlaced: false
            Rectangle {
                width: 18
                height: 3
                radius: 1.5
                color: M.accent
                y: T.barHeight - 1 - 3
                x: lineX.value
            }
            function placeLine() {
                if (bar.activeIndex < 0) return
                var target = bar.activeIndex * 40 + 11
                if (selector.linePlaced) lineX.run(target, 500, E.outElasticQuarter)
                else { lineX.jump(target); selector.linePlaced = true }
            }
        }

        // ---- right cluster --------------------------------------------------
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            // quick actions (replaces the old news/changelog/... stubs): terminal, files, browser,
            // screenshot (region), lock screen
            Repeater {
                model: [
                    { glyph: "\uf120", main: "terminal", cmd: ["kitty"] },
                    { glyph: "\uf07b", main: "files", cmd: ["kitty", "-e", "yazi", "/"] },
                    { glyph: "\uf0ac", main: "browser", cmd: ["firefox"] },
                    { glyph: "\uf030", main: "screenshot", cmd: ["sh", "-c", "mkdir -p \"$HOME/Pictures\" && grim -g \"$(slurp)\" \"$HOME/Pictures/shot-$(date +%Y%m%d-%H%M%S).png\""] },
                    { glyph: "\uf023", main: "lock", cmd: ["loginctl", "lock-session"] }
                ]
                delegate: ToolbarButton {
                    required property var modelData
                    st: bar.st
                    width: 40
                    tooltipRight: true
                    glyph: modelData.glyph
                    tooltipMain: modelData.main
                    onClicked: Quickshell.execDetached(modelData.cmd)
                }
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
                    color: M.text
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
                        color: M.border
                    }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: parent.height * fillAnim.value
                        radius: width / 2
                        color: M.accentFill
                    }
                    Component.onCompleted: fillAnim.jump(vol)

                }
            }

            // ToolbarUserButton: Flow.Padding horizontal = HEIGHT/2 = 20; username (body 16, margin right 5)
            //   + avatar 32x32, CornerRadius 4, shadow radius 4 black 0.1
            ToolbarButton {
                id: userButton
                st: bar.st
                width: 20 + userName.implicitWidth + 5 + 32 + 20

                Text {
                    id: userName
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    text: bar.st ? bar.st.userName : ""
                    color: M.text
                    font.family: bar.st ? bar.st.font : T.defaultFont
                    font.pixelSize: 16
                }
                Rectangle {
                    x: 20 + userName.implicitWidth + 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    radius: M.radiusXs
                    color: M.surface2
                    border.width: 1
                    border.color: M.border
                    Text {
                        anchors.centerIn: parent
                        text: "\u{f0013}"
                        color: M.muted
                        font.family: T.iconFamily
                        font.pixelSize: 20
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
                // fixed width: sized for "88:88:88" so ticking digits never move the toolbar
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
                            text: "88:88:88"
                            font.family: bar.st ? bar.st.font : T.defaultFont
                            font.pixelSize: 16
                            font.letterSpacing: -1.5
                        }
                        Text {
                            id: realTime
                            anchors.centerIn: parent
                            text: Qt.formatDateTime(tick.date, "HH:mm:ss")
                            color: M.text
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
                    color: M.accentFill
                    Text {
                        id: badgeText
                        anchors.centerIn: parent
                        y: -1
                        text: bar.st ? String(bar.st.unread) : "0"
                        color: M.onFill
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
    onActiveIndexChanged: selector.placeLine()
    Component.onCompleted: selector.placeLine()

    SystemClock {
        id: tick
        precision: SystemClock.Seconds
    }
}
