import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../Theme/OsColors.js" as Os
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// osu!lazer toolbar (osu.Game/Overlays/Toolbar/Toolbar.cs) as the top bar:
//   HEIGHT = 40; background OsuColour.Gray(0.1f) = #191919;
//   left cluster: ToolbarSettingsButton + ToolbarHomeButton (ButtonContent.Width *= 1.4 -> 56 each);
//   then ToolbarRulesetSelector: 4 tabs of 40, OpaqueBackground (Gray(30) + Triangles Gray(40)/Gray(20)),
//        ModeButtonLine = Circle 18x3 at the bottom (Y = -1), MoveToX 500 OutElasticQuarter, active icon #00FFAA;
//   right cluster (FillFlow, anchored TopRight): news, changelog, wiki, rankings, beatmap listing, chat,
//        dashboard, music (with volume bar), user (Guest + 32px avatar), clock, notifications (badge).
// Per the task: settings + home are wired (settings is a stub for now, home opens the launcher),
// the 4 ruleset tabs are the clickable workspaces, everything else on the right is a visual stub.
PanelWindow {
    id: bar
    property var st

    anchors { top: true; left: true; right: true }
    implicitHeight: T.barHeight
    exclusiveZone: T.barHeight
    color: "transparent"
    WlrLayershell.namespace: "dots-bar"

    // toolbar background (ToolbarBackground: Box Gray(0.1f))
    Rectangle {
        anchors.fill: parent
        color: Os.toolbarBg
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
        if (hyprActive) Hyprland.dispatch("workspace " + (i + 1))
    }

    // ---- ToolbarBackground.gradientBackground (shown while hovering the empty toolbar):
    //      Box, height 80, anchored bottom, GradientVertical(Gray(0).Opacity(0.7), Gray(0).Opacity(0)),
    //      FadeIn 2500 OutQuint / FadeOut 200 OutQuint
    OsuAnim { id: gradientAlpha; curve: E.outQuint; to: 0; from: 0 }
    Rectangle {
        x: 0
        y: -40                  // bottom-anchored, height 80 -> top sits 40px above the bar
        width: bar.width
        height: 80
        opacity: gradientAlpha.value
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#b3000000" }
            GradientStop { position: 1.0; color: "#00000000" }
        }
    }
    // HoverInterceptor: hover received only when no button consumed it
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onEntered: gradientAlpha.run(1, 2500, E.outQuint)
        onExited: gradientAlpha.run(0, 200, E.outQuint)
    }

    // ---- left buttons: 56 + 56 ---------------------------------------------
    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        ToolbarButton {
            st: bar.st
            width: 56
            glyph: "\u{f08bb}"
            tooltipMain: "settings"
            tooltipSub: "change the way osu! behaves"
            onClicked: { /* settings menu — not implemented yet */ }
        }
        ToolbarButton {
            st: bar.st
            width: 56
            glyph: "\u{f06a1}"
            tooltipMain: "home"
            tooltipSub: "return to the main menu"
            onClicked: if (bar.st) bar.st.launcherOpen = !bar.st.launcherOpen
        }
    }

    // ---- ruleset selector (4 x 40 = 160) ------------------------------------
    Item {
        id: selector
        x: 112
        y: 0
        width: 160
        height: T.barHeight

        // OpaqueBackground: Box Gray(30) + Triangles (ColourLight Gray(40), ColourDark Gray(20), size 100)
        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d")
                ctx.fillStyle = Os.selectorBg
                ctx.fillRect(0, 0, width, height)
                // static approximation of osu.Game/Graphics/Backgrounds/Triangles.cs
                var s = 100
                var h = s * 0.866
                var seed = 20261226
                function next() {
                    seed = (seed * 1103515245 + 12345) & 0x7fffffff
                    return seed / 0x7fffffff
                }
                for (var row = -1; row < height / h + 1; row++) {
                    for (var col = -2; col < width / s + 1; col++) {
                        var x0 = col * s + (Math.abs(row % 2) === 0 ? 0 : s / 2)
                        var y0 = row * h
                        for (var k = 0; k < 2; k++) {
                            var v = next()
                            if (v < 0.62) continue
                            ctx.fillStyle = v > 0.81 ? Os.trianglesDark : Os.trianglesLight
                            ctx.beginPath()
                            if (k === 0) {
                                ctx.moveTo(x0, y0); ctx.lineTo(x0 + s, y0); ctx.lineTo(x0 + s / 2, y0 + h)
                            } else {
                                ctx.moveTo(x0 + s, y0); ctx.lineTo(x0 + s / 2, y0 + h); ctx.lineTo(x0 + s * 1.5, y0 + h)
                            }
                            ctx.closePath()
                            ctx.fill()
                        }
                    }
                }
            }
        }

        Row {
            Repeater {
                model: [
                    { kind: "osu", name: "osu!" },
                    { kind: "taiko", name: "osu!taiko" },
                    { kind: "catch", name: "osu!catch" },
                    { kind: "mania", name: "osu!mania" }
                ]
                delegate: ToolbarButton {
                    id: rulesetButton
                    required property var modelData
                    required property int index
                    st: bar.st
                    width: 40
                    padBottom: 5              // RulesetButton: ButtonContent.Padding.Bottom = 5
                    active: bar.activeIndex === index
                    tooltipMain: modelData.name
                    tooltipSub: "play some " + modelData.name
                    onClicked: bar.selectWorkspace(index)

                    RulesetIcon {
                        anchors.centerIn: parent
                        kind: rulesetButton.modelData.kind
                        color: rulesetButton.active ? Os.activeRuleset : Os.idleIcon
                    }
                }
            }
        }

        // ModeButtonLine: Container (40, 3) at BottomLeft Y = -1 with a Circle (18, 3) inside
        OsuAnim { id: lineX; curve: E.outElasticQuarter; to: 11; from: 11 }
        property bool linePlaced: false
        Rectangle {
            width: 18
            height: 3
            radius: 1.5
            color: "#ffffff"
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
    onActiveIndexChanged: selector.placeLine()
    Component.onCompleted: selector.placeLine()

    // ---- right cluster (stubs) ----------------------------------------------
    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: [
                { glyph: "\u{f046c}", main: "news" },                 // RSS square
                { glyph: "\uf121", main: "changelog" },            // </>
                { glyph: "\u{f0322}", main: "wiki" },                 // laptop
                { glyph: "\u{f0d25}", main: "ranking charts" },       // podium/trophy
                { glyph: "\u{f0223}", main: "beatmap listing" },      // sheet with note
                { glyph: "\u{f036a}", main: "chat", sub: "join the real-time discussion" },
                { glyph: "\u{f059f}", main: "dashboard" },            // globe
            ]
            delegate: ToolbarButton {
                required property var modelData
                st: bar.st
                width: 40
                tooltipRight: true
                glyph: modelData.glyph
                tooltipMain: modelData.main
                tooltipSub: modelData.sub || ""
            }
        }

        // ToolbarMusicButton: ButtonContent auto width; Flow.Padding horizontal = HEIGHT/4 = 10;
        //   icon 20 + volumeDisplay 3x20 with Margin left 7.5 right 2.5
        ToolbarButton {
            st: bar.st
            width: 10 + 20 + 7.5 + 3 + 2.5 + 10
            tooltipRight: true
            tooltipMain: "now playing"
            tooltipSub: "manage the currently playing track"

            Text {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "\u{f075a}"
                color: Os.idleIcon
                font.family: T.iconFamily
                font.pixelSize: T.iconSize
            }
            Item {
                x: 10 + 20 + 7.5
                y: (T.barHeight - 20) / 2
                width: 3
                height: 20
                Rectangle {
                    anchors.fill: parent
                    radius: 1.5
                    color: "#40ffffff"        // Color4.White.Opacity(0.25f)
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: parent.height * 0.6
                    radius: 1.5
                    color: "#ffffff"
                }
            }
        }

        // ToolbarUserButton: Flow.Padding horizontal = HEIGHT/2 = 20; username (body 16, margin right 5)
        //   + avatar 32x32, CornerRadius 4, shadow radius 4 black 0.1
        ToolbarButton {
            id: userButton
            st: bar.st
            width: 20 + guestName.implicitWidth + 5 + 32 + 20

            Text {
                id: guestName
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                text: "Guest"
                color: Os.idleIcon
                font.family: bar.st ? bar.st.font : T.defaultFont
                font.pixelSize: 16
            }
            Rectangle {
                x: 20 + guestName.implicitWidth + 5
                anchors.verticalCenter: parent.verticalCenter
                width: 32
                height: 32
                radius: 4
                color: "#ffffff"
                Text {
                    anchors.centerIn: parent
                    text: "\u{f0013}"
                    color: "#9a9a9a"
                    font.family: T.iconFamily
                    font.pixelSize: 20
                }
            }
        }

        // ToolbarClock: Container Padding 3 -> hover bg; FillFlow Spacing 5, Padding 10:
        //   AnalogClockDisplay (22) + DigitalClockDisplay
        ToolbarButton {
            id: clockButton
            st: bar.st
            hoverInMs: 200
            hoverOutMs: 200
            width: 3 + 10 + 22 + 5 + digital.implicitWidth + 10 + 3

            Row {
                x: 3 + 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5

                AnalogClock {
                    anchors.verticalCenter: parent.verticalCenter
                }

                Item {
                    id: digital
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: Math.max(realTime.implicitWidth, runningRow.implicitWidth)
                    implicitHeight: 14 + runningRow.implicitHeight

                    // realTime: OsuFont.Default.With(fixedWidth: true), Spacing (-1.5, 0), "HH:mm:ss"
                    Text {
                        id: realTime
                        x: 0
                        y: 0
                        text: Qt.formatDateTime(tick.date, "HH:mm:ss")
                        color: "#ffffff"
                        font.family: bar.st ? bar.st.font : T.defaultFont
                        font.pixelSize: 16
                        font.letterSpacing: -1.5
                    }
                    // runningText: Y = 14, PinkLight, Spacing 2: "running" size 10 SemiBold + gameTime
                    Row {
                        id: runningRow
                        x: 0
                        y: 14
                        spacing: 2
                        Text {
                            text: "в игре"
                            color: Os.pinkLight
                            font.family: bar.st ? bar.st.font : T.defaultFont
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: "00:00:00"
                            color: Os.pinkLight
                            font.family: bar.st ? bar.st.font : T.defaultFont
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: -0.5
                        }
                    }
                }
            }
        }

        // ToolbarNotificationButton: bell + CountCircle (Height 16, Origin Centre,
        //   Position (0.7, 0.25) of the button, Color4.Red, text 14 Bold white, Padding 5)
        ToolbarButton {
            id: notificationButton
            st: bar.st
            width: 40
            tooltipRight: true
            glyph: "\u{f009c}"
            tooltipMain: "notifications"
            tooltipSub: "waiting for 'ya"

            Rectangle {
                x: 0.7 * 40 - width / 2
                y: 0.25 * T.barHeight - height / 2
                height: 16
                width: badgeText.implicitWidth + 10
                radius: height / 2
                color: Os.badgeRed
                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    y: -1
                    text: "1"
                    color: "#ffffff"
                    font.family: bar.st ? bar.st.font : T.defaultFont
                    font.pixelSize: 14
                    font.bold: true
                }
            }
        }
    }

    SystemClock {
        id: tick
        precision: SystemClock.Seconds
    }
}
