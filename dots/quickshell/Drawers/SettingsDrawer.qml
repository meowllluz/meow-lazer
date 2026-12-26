import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Meow.js" as M
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// Settings overlay — osu.Game/Overlays/SettingsPanel.cs + SettingsSidebar.cs:
//   TRANSITION_LENGTH = 600; sidebar EXPANDED_WIDTH = 170 (CONTRACTED_WIDTH = 60),
//   content PANEL_WIDTH = 400, WIDTH = 170 + 400 = 570;
//   PopIn:  ContentContainer.MoveToX(0, 600, OutQuint); Sidebar.MoveToX(0, 600, OutQuint);
//           this.FadeTo(1, 300, OutQuint)
//   PopOut: ContentContainer.MoveToX(-WIDTH, 600, OutQuint); Sidebar.MoveToX(-sidebar_width, 600, OutQuint);
//           this.FadeTo(0, 300, OutQuint)
//   colours: OverlayColourProvider(Purple): Background4 #302e38 (content), Background5 #24222a (sidebar)
// Content is a placeholder for now (stub).
PanelWindow {
    id: win
    property var st
    readonly property bool open: st ? st.settingsOpen : false
    property bool shown: false

    onOpenChanged: {
        if (open) {
            hideTimer.stop()
            shown = true
            slide.run(1, 600, E.outQuint)
            fade.run(1, 300, E.outQuint)
            dim.run(0.5, 500, E.outQuint)
        } else if (shown) {
            slide.run(0, 600, E.outQuint)
            fade.run(0, 300, E.outQuint)
            dim.run(0, 500, E.outQuint)
            hideTimer.restart()
        }
    }
    visible: shown
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors { top: true; left: true; right: true; bottom: true }
    margins.top: T.barPx

    OsuAnim { id: slide; curve: E.outQuint; to: 0; from: 0 }
    OsuAnim { id: fade; curve: E.outQuint; to: 0; from: 0 }
    // OsuGame.cs updateBlockingOverlayFade(): ScreenContainer.FadeColour(
    //     visibleBlockingOverlays.Any() ? OsuColour.Gray(0.5f) : White, 500, OutQuint)
    // Gray(0.5f) == black at 50% alpha; the screen behind a blocking overlay dims in 500 OutQuint.
    OsuAnim { id: dim; curve: E.outQuint; to: 0; from: 0 }
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: dim.value
    }
    Timer { id: hideTimer; interval: 640; onTriggered: win.shown = false }

    Item {
        width: win.width / T.uiScale
        height: win.height / T.uiScale
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }

        // BlockScreenWideMouse: click outside the panel hides the overlay
        MouseArea {
            anchors.fill: parent
            onClicked: if (win.st) win.st.settingsOpen = false
        }

        Item {
            anchors.fill: parent
            opacity: fade.value

            // ---- sidebar: 170 wide, slides from -170 to 0 -------------------
            Rectangle {
                width: 170
                height: parent.height
                color: M.bg
                border.width: 1
                border.color: M.border
                x: -170 * (1 - slide.value)

                Column {
                    y: 20
                    width: parent.width
                    spacing: 0
                    Repeater {
                        model: [
                            { glyph: "\u{f08bb}", name: "General" },
                            { glyph: "\u{f03d8}", name: "Skin" },
                            { glyph: "\u{f030c}", name: "Input devices" },
                            { glyph: "\u{f0379}", name: "Interface" },
                            { glyph: "\u{f0296}", name: "Gameplay" },
                            { glyph: "\u{f057e}", name: "Audio" },
                            { glyph: "\uf108", name: "Graphics" },
                            { glyph: "\uf0ac", name: "Network" },
                            { glyph: "\u{f05b7}", name: "Maintenance" },
                            { glyph: "\u{f00e4}", name: "Debug" }
                        ]
                        delegate: Item {
                            id: sideRow
                            required property var modelData
                            required property int index
                            width: 170
                            height: 44
                            Rectangle {
                                visible: sideRow.index === 0      // first section shown as selected (stub)
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                width: 3
                                height: 20
                                radius: 1.5
                                color: M.accent
                            }
                            Text {
                                anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                                text: sideRow.modelData.glyph
                                color: M.muted
                                font.family: T.iconFamily
                                font.pixelSize: 20
                            }
                            Text {
                                anchors { left: parent.left; leftMargin: 52; verticalCenter: parent.verticalCenter }
                                text: sideRow.modelData.name
                                color: sideRow.index === 0 ? "#ffffff" : M.text
                                font.family: win.st ? win.st.font : T.defaultFont
                                font.pixelSize: 16
                            }
                        }
                    }
                }
            }

            // ---- content: 400 wide, slides from x=-400 to x=170 ---------------
            Rectangle {
                width: 400
                height: parent.height
                color: M.bg
                border.width: 1
                border.color: M.border
                x: -400 + 570 * slide.value

                Text {
                    x: 20
                    y: 20
                    text: "settings"
                    color: M.text
                    font.family: win.st ? win.st.font : T.defaultFont
                    font.pixelSize: 32
                    font.bold: true
                }
                Text {
                    x: 22
                    y: 64
                    text: "change the way osu! behaves"
                    color: M.muted
                    font.family: win.st ? win.st.font : T.defaultFont
                    font.pixelSize: 15
                }
                Text {
                    x: 22
                    y: 116
                    text: "Nothing here yet."
                    color: M.muted
                    font.family: win.st ? win.st.font : T.defaultFont
                    font.pixelSize: 16
                }
            }
        }
    }
}
