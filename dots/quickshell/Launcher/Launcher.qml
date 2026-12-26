import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Theme/OsColors.js" as Os
import "../Components"

// Launcher in the osu!lazer design language (layout in osu 40 px units, scaled by T.uiScale):
//   blocking overlay: dim = OsuGame.cs updateBlockingOverlayFade Gray(0.5f), 500 OutQuint
//   centred panel 720x520 in the toolbar palette: bg Gray(0.1) #191919, field #1e1e1e (Triangles Gray(30)),
//     focus border #00ffaa (ActiveRuleset), hover = Gray(80) additive (≈ white 24.5%), highlight #00ffaa
//   PopIn: MoveToY(0, 600, OutQuint) from above + FadeTo(1, 300, OutQuint)  (SettingsPanel.cs curves)
//   PopOut: MoveToY(-height, 600, OutQuint) + FadeTo(0, 300, OutQuint)
//   OsuTextBox: height 40, CornerRadius 5, Background5 (#24222a) -> focused Background4,
//     border Highlight1 (#8c66ff); placeholder Foreground1 (#948fa3); text 16 white
//   DrawableOsuMenuItem: TEXT_SIZE 17, MARGIN_HORIZONTAL 10, MARGIN_VERTICAL 4,
//     hover BackgroundColourHover #172023, Highlighted text #ffcc22, bold crossfade 80 OutQuint
PanelWindow {
    id: win
    property var st

    readonly property bool open: st ? st.launcherOpen : false
    property bool shown: false
    property string query: ""
    property int selected: 0

    visible: shown
    anchors { top: true; left: true; right: true; bottom: true }
    margins.top: T.barPx
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var apps: {
        var out = []
        var all = DesktopEntries.applications.values
        var q = query.trim().toLowerCase()
        for (var i = 0; i < all.length; i++) {
            var e = all[i]
            if (e.noDisplay) continue
            if (q === "" || (e.name || "").toLowerCase().indexOf(q) >= 0
                || (e.genericName || "").toLowerCase().indexOf(q) >= 0
                || (e.comment || "").toLowerCase().indexOf(q) >= 0) out.push(e)
        }
        out.sort(function (a, b) { return (a.name || "").localeCompare(b.name || "") })
        return out
    }

    function launch() {
        var e = apps[selected]
        if (!e) return
        e.execute()
        st.launcherOpen = false
    }

    OsuAnim { id: slide; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: fade; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: dim; curve: E.outQuint; from: 0; to: 0 }

    onOpenChanged: {
        if (open) {
            hideTimer.stop()
            query = ""
            selected = 0
            shown = true
            slide.run(1, 600, E.outQuint)
            fade.run(1, 300, E.outQuint)
            dim.run(0.5, 500, E.outQuint)
            Qt.callLater(function () { search.forceActiveFocus() })
        } else if (shown) {
            slide.run(0, 600, E.outQuint)
            fade.run(0, 300, E.outQuint)
            dim.run(0, 500, E.outQuint)
            hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 640; onTriggered: win.shown = false }
    onQueryChanged: selected = 0

    Item {
        id: root
        width: win.width / T.uiScale
        height: win.height / T.uiScale
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: dim.value
        }
        // click on the desktop / another window closes the launcher
        MouseArea {
            anchors.fill: parent
            onClicked: if (win.st) win.st.launcherOpen = false
        }

        Rectangle {
            id: panel
            width: 720
            height: Math.min(520, root.height - 16)
            readonly property real baseY: Math.round((root.height - height) / 2)
            x: Math.round((root.width - width) / 2)
            y: baseY - (1 - slide.value) * (baseY + height)
            radius: 5
            color: Os.toolbarBg
            border.width: 1
            border.color: "#2b2b2b"
            opacity: fade.value

            // search box — OsuTextBox
            Rectangle {
                id: searchBox
                x: 20; y: 20
                width: parent.width - 40
                height: 40
                radius: 5
                color: search.activeFocus ? Os.grayByte(40) : Os.selectorBg
                border.width: search.activeFocus ? 2 : 0
                border.color: Os.activeRuleset
                Behavior on color { ColorAnimation { duration: 100; easing.type: Easing.OutQuint } }

                TextInput {
                    id: search
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    color: "#ffffff"
                    font.family: win.st ? win.st.font : T.defaultFont
                    font.pixelSize: 16
                    selectionColor: Os.activeRuleset
                    selectedTextColor: "#000000"
                    clip: true

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: "type to search"
                        color: "#8c8c8c"
                        font.family: win.st ? win.st.font : T.defaultFont
                        font.pixelSize: 16
                    }

                    Keys.onEscapePressed: win.st.launcherOpen = false
                    Keys.onDownPressed: win.selected = Math.min(win.apps.length - 1, win.selected + 1)
                    Keys.onUpPressed: win.selected = Math.max(0, win.selected - 1)
                    Keys.onReturnPressed: win.launch()
                    Keys.onEnterPressed: win.launch()
                }
            }

            ListView {
                id: list
                anchors { left: parent.left; right: parent.right; top: searchBox.bottom; bottom: parent.bottom }
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                anchors.topMargin: 10
                anchors.bottomMargin: 12
                clip: true
                model: win.apps
                currentIndex: win.selected
                boundsBehavior: Flickable.StopAtBounds
                spacing: 0

                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 56

                    readonly property bool hi: index === win.selected || mouse.containsMouse

                    OsuAnim { id: boldIn; curve: E.outQuint; from: 0; to: 0 }
                    onHiChanged: boldIn.run(hi ? 1 : 0, 80, E.outQuint)
                    Component.onCompleted: boldIn.jump(hi ? 1 : 0)

                    // hover = ToolbarButton HoverBackground (Gray(80) additive ≈ white 24.5%), 300 OutQuint
                    Rectangle {
                        anchors.fill: parent
                        radius: 4
                        color: Os.a("#ffffff", Os.hoverWhite)
                        opacity: boldIn.value
                    }
                    // icon plate (ToolbarButton content 40x40, CornerRadius 6, Gray(40))
                    Rectangle {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 40; height: 40
                        radius: 6
                        color: Os.grayByte(40)
                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 28
                            source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon) : ""
                        }
                    }
                    Text {
                        x: 10 + 40 + 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.name
                        color: "#ffffff"
                        opacity: 1 - boldIn.value
                        font.family: win.st ? win.st.font : T.defaultFont
                        font.pixelSize: 20
                    }
                    Text {
                        x: 10 + 40 + 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.name
                        color: Os.activeRuleset
                        opacity: boldIn.value
                        font.family: win.st ? win.st.font : T.defaultFont
                        font.pixelSize: 20
                        font.bold: true
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: win.selected = row.index
                        onClicked: { win.selected = row.index; win.launch() }
                    }
                }
            }
        }
    }
}
