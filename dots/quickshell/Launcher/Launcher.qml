import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"

// Launcher in the Meow Linux look (DESIGN.md): a line-art drawer attached to the BOTTOM edge,
// not floating in the middle — it slides up from below (ease-emph), rounded top corners (28),
// hairline border, ink plate. Every row sits on its own plate (surface + hairline border);
// the selected row gets the accent border + pink glow (like .req-card:hover on the site).
// The search field is at the bottom of the panel, always highlighted with the accent border.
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

    OsuAnim { id: slide; curve: M.easeEmph; from: 0; to: 0 }
    OsuAnim { id: fade; curve: M.easeStd; from: 0; to: 0 }
    OsuAnim { id: dim; curve: M.easeStd; from: 0; to: 0 }

    onOpenChanged: {
        if (open) {
            hideTimer.stop()
            query = ""
            selected = 0
            shown = true
            slide.run(1, 460, M.easeEmph)
            fade.run(1, 240, M.easeStd)
            dim.run(0.5, 300, M.easeStd)
            Qt.callLater(function () { search.forceActiveFocus() })
        } else if (shown) {
            slide.run(0, 380, M.easeEmph)
            fade.run(0, 220, M.easeStd)
            dim.run(0, 260, M.easeStd)
            hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 400; onTriggered: win.shown = false }
    onQueryChanged: selected = 0
    onSelectedChanged: list.positionViewAtIndex(selected, ListView.Contain)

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
        // click outside the drawer closes it
        MouseArea {
            anchors.fill: parent
            onClicked: if (win.st) win.st.launcherOpen = false
        }

        Rectangle {
            id: panel
            width: Math.min(760, root.width - 32)
            height: Math.min(470, root.height - 24)
            x: Math.round((root.width - width) / 2)
            // attached to the bottom: the bottom corners sit outside the screen edge
            readonly property real sink: 28
            y: root.height - height + sink + (1 - slide.value) * (height + sink)
            radius: M.radiusL
            color: M.bg
            border.width: 1
            border.color: M.border
            opacity: fade.value

            // results (each on its own plate)
            ListView {
                id: list
                anchors { left: parent.left; right: parent.right; top: parent.top; bottom: searchBox.top }
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 24
                anchors.bottomMargin: 14
                clip: true
                model: win.apps
                currentIndex: win.selected
                boundsBehavior: Flickable.StopAtBounds
                spacing: 8

                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 54

                    readonly property bool hi: index === win.selected || mouse.containsMouse

                    OsuAnim { id: hiAnim; curve: M.easeStd; from: 0; to: 0 }
                    onHiChanged: hiAnim.run(hi ? 1 : 0, hi ? 180 : 300, M.easeStd)
                    Component.onCompleted: hiAnim.jump(hi ? 1 : 0)

                    // plate under EVERY row, the selected / hovered one gets the accent border + glow
                    Rectangle {
                        anchors.fill: parent
                        radius: M.radiusS
                        color: hiAnim.value > 0.5 ? M.surface2 : M.surface
                        border.width: 1
                        border.color: Qt.rgba(1, 0.42, 0.58, 0.2 + 0.7 * hiAnim.value)
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: M.radiusS
                        color: M.accentFill
                        opacity: 0.26 * hiAnim.value
                        visible: opacity > 0.002
                        layer.enabled: true
                        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 36; autoPaddingEnabled: true }
                    }

                    IconImage {
                        id: appIcon
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 24
                        source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon) : ""
                    }
                    Text {
                        anchors.left: appIcon.right
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - appIcon.x - appIcon.width - 16 - 64
                        text: row.modelData.name
                        color: hiAnim.value > 0.5 ? M.accent : M.text
                        elide: Text.ElideRight
                        font.family: M.fontSans
                        font.pixelSize: 17
                        font.weight: hiAnim.value > 0.5 ? Font.Medium : Font.Normal
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        visible: row.hi
                        text: "open"
                        color: M.accent
                        font.family: M.fontMono
                        font.pixelSize: 10
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: win.selected = row.index
                        onClicked: { win.selected = row.index; win.launch() }
                    }
                }
            }

            // search field — bottom of the panel, always accented
            Rectangle {
                id: searchBox
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.bottomMargin: 22
                height: 54
                radius: M.radiusS
                color: M.surface
                border.width: search.activeFocus ? 2 : 1
                border.color: M.accent

                Text {
                    id: searchGlyph
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\uf002"
                    color: M.accent
                    font.family: T.iconFamily
                    font.pixelSize: 15
                }
                TextInput {
                    id: search
                    anchors { left: searchGlyph.right; right: parent.right; verticalCenter: parent.verticalCenter }
                    anchors.leftMargin: 12
                    anchors.rightMargin: 14
                    color: M.text
                    font.family: M.fontSans
                    font.pixelSize: 17
                    selectionColor: M.accentFill
                    selectedTextColor: M.onFill
                    clip: true

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: "search apps"
                        color: M.muted
                        font.family: M.fontMono
                        font.pixelSize: 13
                    }

                    Keys.onEscapePressed: win.st.launcherOpen = false
                    Keys.onDownPressed: win.selected = Math.min(win.apps.length - 1, win.selected + 1)
                    Keys.onUpPressed: win.selected = Math.max(0, win.selected - 1)
                    Keys.onReturnPressed: win.launch()
                    Keys.onEnterPressed: win.launch()
                }
            }
        }
    }
}
