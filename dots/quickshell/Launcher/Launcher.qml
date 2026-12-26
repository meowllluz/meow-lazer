import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../Theme/Palette.js" as P
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// osu!-lazer styled launcher: search box (OsuTextBox: 40 high, radius 5) and a
// DrawableOsuMenuItem-style list (hover = bold crossfade 80ms OutQuint).
PanelWindow {
    id: win
    property var st
    property string query: ""
    property int selected: 0

    visible: st.launcherOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: win.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors { top: true; left: true; right: true }
    margins {
        top: T.barPx + Math.round(10 * T.uiScale)
        left: Math.max(0, Math.round((screen.width - 560) / 2))
        right: Math.max(0, Math.round((screen.width - 560) / 2))
    }
    implicitHeight: 460

    // filtered applications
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

    function open() {
        query = ""
        selected = 0
        Qt.callLater(function () { search.forceActiveFocus() })
    }
    function launch() {
        var e = apps[selected]
        if (!e) return
        e.execute()
        st.launcherOpen = false
    }

    Connections {
        target: win
        function onVisibleChanged() { if (win.visible) win.open() }
    }
    onQueryChanged: { selected = 0 }

    Rectangle {
        anchors.fill: parent
        radius: T.radiusCard
        color: P.surfaceContainer
        border.width: 1
        border.color: P.outlineVariant

        // fade/slide in (WaveOverlayContainer: FadeIn 100 OutQuint)
        opacity: win.visible ? 1 : 0
        y: win.visible ? 0 : -12
        Behavior on opacity { NumberAnimation { duration: 100; easing.type: Easing.OutQuint } }
        Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }

        Text {
            id: title
            anchors { left: parent.left; top: parent.top; margins: 16 }
            text: "home"
            color: P.onSurface
            font.family: win.st ? win.st.font : T.defaultFont
            font.pixelSize: T.fontSizeTitle
            font.bold: true
        }
        Text {
            id: subtitle
            anchors { left: title.left; top: title.bottom; leftMargin: 2 }
            text: "return to the main menu"
            color: P.onSurfaceVariant
            font.family: win.st ? win.st.font : T.defaultFont
            font.pixelSize: T.fontSizeCaption
        }

        Rectangle {
            id: searchBox
            anchors { left: parent.left; right: parent.right; top: subtitle.bottom; leftMargin: 16; rightMargin: 16; topMargin: 12 }
            height: T.buttonHeight
            radius: T.radiusField
            color: P.surfaceContainerHigh
            border.width: search.activeFocus ? 1 : 0
            border.color: P.primary

            TextInput {
                id: search
                anchors { left: parent.left; right: icon.left; verticalCenter: parent.verticalCenter }
                anchors.leftMargin: 14
                anchors.rightMargin: 8
                color: P.onSurface
                font.family: win.st ? win.st.font : T.defaultFont
                font.pixelSize: 16
                selectionColor: P.primary
                selectedTextColor: P.onPrimary
                clip: true

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text === ""
                    text: "type to search"
                    color: P.onSurfaceVariant
                    font.family: win.st ? win.st.font : T.defaultFont
                    font.pixelSize: 16
                }

                Keys.onEscapePressed: win.st.launcherOpen = false
                Keys.onDownPressed: { win.selected = Math.min(win.apps.length - 1, win.selected + 1) }
                Keys.onUpPressed: { win.selected = Math.max(0, win.selected - 1) }
                Keys.onReturnPressed: win.launch()
                Keys.onEnterPressed: win.launch()
            }
            Text {
                id: icon
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                text: "\uf002"
                color: P.onSurfaceVariant
                font.family: T.iconFamily
                font.pixelSize: T.iconSize
            }
        }

        ListView {
            id: list
            anchors { left: parent.left; right: parent.right; top: searchBox.bottom; bottom: parent.bottom }
            anchors.leftMargin: 8; anchors.rightMargin: 8; anchors.topMargin: 10; anchors.bottomMargin: 26
            clip: true
            model: win.apps
            currentIndex: win.selected
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                width: list.width
                height: T.buttonHeight

                readonly property bool hovered: mouse.containsMouse
                readonly property bool current: index === win.selected

                Rectangle {
                    anchors.fill: parent
                    radius: T.radius
                    color: row.hovered || row.current ? P.a(row.current ? P.primary : P.onSurface, 0.12) : "transparent"
                    Behavior on color { ColorAnimation { duration: 80; easing.type: Easing.OutQuint } }
                }
                IconImage {
                    id: appIcon
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 22
                    source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon) : ""
                }
                Text {
                    anchors { left: appIcon.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    text: row.modelData.name
                    color: row.current ? P.osuYellow : (row.hovered ? P.onSurface : P.onSurfaceVariant)
                    font.family: win.st ? win.st.font : T.defaultFont
                    font.pixelSize: 16
                    font.bold: row.hovered || row.current
                }
                Text {
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    text: row.modelData.genericName || ""
                    color: P.onSurfaceVariant
                    opacity: 0.7
                    font.family: win.st ? win.st.font : T.defaultFont
                    font.pixelSize: 12
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { win.selected = row.index; win.launch() }
                }
            }
        }

        Text {
            anchors { right: parent.right; bottom: parent.bottom; margins: 12 }
            text: "↑↓  enter  esc"
            color: P.onSurfaceVariant
            font.family: T.iconFamily
            font.pixelSize: 12
            opacity: 0.8
        }
    }
}
