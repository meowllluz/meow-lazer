import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"

// Bottom-docked launcher drawer, compact line-art (DESIGN.md): ink plate radius 28, hairline
// border, attached to the bottom edge. Two modes switched with Tab:
//   apps      — search field is the bottom strip (> prompt), app list above it, one hairline
//               plate per row, the selected row gets the accent border.
//   wallpapers- preview of the wallpapers found on disk, left/right arrows cycle, Enter applies
//               (all monitors or just this one, per the "wallpaper on all monitors" setting).
PanelWindow {
    id: win
    property var st

    readonly property bool open: st ? st.launcherOpen : false
    property bool shown: false
    property string mode: "apps"          // "apps" | "wallpapers"
    property string query: ""
    property int selected: 0
    property int wallIndex: 0

    visible: shown
    anchors { top: true; left: true; right: true; bottom: true }
    margins.top: T.barPx
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property string screenName: screen ? screen.name : ""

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
    function setMode(m) {
        if (mode === m) return
        mode = m
        if (m === "wallpapers") {
            var ws = st ? st.wallpapers : []
            var cur = st ? st.wallpaperFor(screenName) : ""
            var i = ws.indexOf(cur)
            wallIndex = i >= 0 ? i : 0
            Qt.callLater(function () { catcher.forceActiveFocus() })
        } else {
            Qt.callLater(function () { search.forceActiveFocus() })
        }
    }
    function stepWall(d) {
        var ws = st ? st.wallpapers : []
        if (ws.length === 0) return
        wallIndex = (wallIndex + d + ws.length) % ws.length
    }
    function applyWall() {
        var ws = st ? st.wallpapers : []
        if (ws.length === 0) return
        st.applyWallpaper(ws[wallIndex], st.wallpaperAll, screenName)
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
            mode = "apps"
            shown = true
            slide.run(1, 420, M.easeEmph)
            fade.run(1, 220, M.easeStd)
            dim.run(0.5, 300, M.easeStd)
            Qt.callLater(function () { search.forceActiveFocus() })
        } else if (shown) {
            slide.run(0, 340, M.easeEmph)
            fade.run(0, 200, M.easeStd)
            dim.run(0, 260, M.easeStd)
            hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 360; onTriggered: win.shown = false }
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
        MouseArea {
            anchors.fill: parent
            onClicked: if (win.st) win.st.launcherOpen = false
        }

        // keyboard catcher for the wallpaper mode
        Item {
            id: catcher
            width: 1; height: 1
            focus: false
            Keys.onTabPressed: win.setMode("apps")
            Keys.onLeftPressed: win.stepWall(-1)
            Keys.onRightPressed: win.stepWall(1)
            Keys.onReturnPressed: win.applyWall()
            Keys.onEnterPressed: win.applyWall()
            Keys.onEscapePressed: win.st.launcherOpen = false
        }

        Rectangle {
            id: panel
            width: 620
            height: win.mode === "apps" ? 372 : 424
            x: Math.round((root.width - width) / 2)
            readonly property real sink: 26
            y: root.height - height + sink + (1 - slide.value) * (height + sink)
            radius: M.radiusL
            color: M.bg
            border.width: 1
            border.color: M.border
            opacity: fade.value
            Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            // ---- mode tabs (top strip) ----
            Item {
                id: head
                x: 26
                y: 0
                width: parent.width - 52
                height: 42

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 22
                    Repeater {
                        model: [{ k: "apps", t: "apps" }, { k: "wallpapers", t: "wallpapers" }]
                        delegate: Item {
                            required property var modelData
                            width: tabText.implicitWidth
                            height: 24
                            Text {
                                id: tabText
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.t
                                color: win.mode === modelData.k ? M.accent : M.muted
                                font.family: M.fontMono
                                font.pixelSize: 12
                            }
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: 1
                                color: M.accent
                                opacity: win.mode === modelData.k ? 1 : 0
                            }
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.setMode(modelData.k)
                            }
                        }
                    }
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "tab"
                    color: M.muted
                    font.family: M.fontMono
                    font.pixelSize: 10
                }
            }
            Rectangle {
                id: headLine
                x: 26
                width: parent.width - 52
                y: head.y + head.height
                height: 1
                color: M.border
            }

            // =================== apps mode ===================
            ListView {
                id: list
                visible: win.mode === "apps"
                anchors { left: parent.left; right: parent.right; top: headLine.bottom; bottom: searchBox.top }
                anchors.leftMargin: 26
                anchors.rightMargin: 26
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                clip: true
                model: win.apps
                currentIndex: win.selected
                boundsBehavior: Flickable.StopAtBounds
                spacing: 4

                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 44

                    readonly property bool hi: index === win.selected || mouse.containsMouse

                    Rectangle {
                        anchors.fill: parent
                        radius: M.radiusXs + 2
                        color: row.hi ? M.surface2 : M.surface
                        border.width: 1
                        border.color: row.hi ? M.accent : M.border

                        IconImage {
                            id: appIcon
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 20
                            source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon) : ""
                        }
                        Text {
                            anchors.left: appIcon.right
                            anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - appIcon.x - appIcon.width - 14 - 16
                            text: row.modelData.name
                            color: row.hi ? M.accent : M.text
                            elide: Text.ElideRight
                            font.family: M.fontSans
                            font.pixelSize: 15
                        }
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

            // bottom strip: search (apps) — accent prompt, hairline underline instead of a box
            Item {
                id: searchBox
                visible: win.mode === "apps"
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                anchors.leftMargin: 26
                anchors.rightMargin: 26
                anchors.bottomMargin: 14
                height: 52

                Text {
                    id: prompt
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: ">"
                    color: M.accent
                    font.family: M.fontMono
                    font.pixelSize: 17
                    font.bold: true
                }
                TextInput {
                    id: search
                    anchors { left: prompt.right; right: parent.right; verticalCenter: parent.verticalCenter }
                    anchors.leftMargin: 12
                    color: M.text
                    font.family: M.fontMono
                    font.pixelSize: 16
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
                    Keys.onTabPressed: win.setMode("wallpapers")
                    Keys.onDownPressed: win.selected = Math.min(win.apps.length - 1, win.selected + 1)
                    Keys.onUpPressed: win.selected = Math.max(0, win.selected - 1)
                    Keys.onReturnPressed: win.launch()
                    Keys.onEnterPressed: win.launch()
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: search.activeFocus ? M.accent : M.border
                    Behavior on color { ColorAnimation { duration: 160 } }
                }
            }

            // =================== wallpapers mode ===================
            Item {
                id: wallPane
                visible: win.mode === "wallpapers"
                anchors { left: parent.left; right: parent.right; top: headLine.bottom; bottom: parent.bottom }
                anchors.leftMargin: 26
                anchors.rightMargin: 26
                anchors.topMargin: 12
                anchors.bottomMargin: 40

                readonly property var ws: win.st ? win.st.wallpapers : []
                readonly property string cur: ws.length > 0 ? ws[Math.min(win.wallIndex, ws.length - 1)] : ""

                Rectangle {
                    id: previewFrame
                    anchors { left: parent.left; right: parent.right; top: parent.top; bottom: hintRow.top }
                    anchors.bottomMargin: 10
                    radius: M.radiusS
                    color: M.surface
                    border.width: 1
                    border.color: M.border
                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: 2
                        source: wallPane.cur !== "" ? "file://" + wallPane.cur : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: wallPane.ws.length === 0
                        text: "no wallpapers in ~/Pictures"
                        color: M.muted
                        font.family: M.fontMono
                        font.pixelSize: 12
                    }

                    // arrow buttons
                    Repeater {
                        model: [{ d: -1, g: "\uf104" }, { d: 1, g: "\uf105" }]
                        delegate: Item {
                            required property var modelData
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: modelData.d < 0 ? parent.left : undefined
                            anchors.right: modelData.d < 0 ? undefined : parent.right
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            width: 34; height: 34
                            Rectangle {
                                anchors.fill: parent
                                radius: M.radiusXs
                                color: M.bg
                                border.width: 1
                                border.color: arrowMa.containsMouse ? M.accent : M.border
                                opacity: arrowMa.containsMouse ? 0.95 : 0.7
                            }
                            Text {
                                anchors.centerIn: parent
                                text: modelData.g
                                color: M.text
                                font.family: T.iconFamily
                                font.pixelSize: 14
                            }
                            MouseArea {
                                id: arrowMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.stepWall(modelData.d)
                            }
                        }
                    }
                }

                Item {
                    id: hintRow
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 28

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: (win.wallIndex + 1) + " / " + wallPane.ws.length + "  ·  " + (wallPane.cur !== "" ? wallPane.cur.split("/").pop() : "")
                        color: M.text
                        font.family: M.fontMono
                        font.pixelSize: 11
                        elide: Text.ElideMiddle
                        width: parent.width - 250
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u2190 \u2192  enter apply  ·  " + (win.st && win.st.wallpaperAll ? "all monitors" : "this monitor")
                        color: M.muted
                        font.family: M.fontMono
                        font.pixelSize: 11
                    }
                }
            }
        }
    }
}
