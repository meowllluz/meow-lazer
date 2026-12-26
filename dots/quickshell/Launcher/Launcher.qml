import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Bottom-docked launcher drawer in the Meow line-art look. Two modes on Tab:
//   apps       - app list + a search strip at the bottom (> prompt, hairline underline, blinking
//                caret). All key handling lives on the root item, so typing works even though the
//                text is not a focused TextInput: printable keys append, Backspace deletes, arrows
//                move the selection, Enter launches.
//   wallpapers - big preview, left/right arrows cycle through the wallpaper folder, Enter applies
//                (all monitors or this screen, per the all-monitors setting).
// Tall by design: 520 units for apps, 640 for wallpapers (clamped to the screen).
PanelWindow {
    id: win
    property var st

    readonly property bool open: st ? st.launcherOpen : false
    property bool shown: false
    property string mode: "apps"
    readonly property string query: st ? st.launcherQuery : ""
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
    readonly property var wallList: st ? st.wallpapers : []
    readonly property string curWall: wallList.length > 0 ? wallList[Math.min(wallIndex, wallList.length - 1)] : ""

    function launch() {
        var e = apps[selected]
        if (!e) return
        e.execute()
        st.launcherOpen = false
    }
    function setMode(m) {
        if (mode === m) return
        winTransition.run(1, 1, E.linear)
        mode = m
        if (m === "wallpapers") {
            var ws = wallList
            var cur = st ? st.wallpaperFor(screenName) : ""
            var i = ws.indexOf(cur)
            wallIndex = i >= 0 ? i : 0
        }
        root.forceActiveFocus()
    }
    function stepWall(d) {
        if (wallList.length === 0) return
        wallIndex = (wallIndex + d + wallList.length) % wallList.length
        wallFade.jump(0)
        wallFade.run(1, 240, M.easeStd)
    }
    function applyWall() {
        if (curWall === "") return
        st.applyWallpaper(curWall, st.wallpaperAll, screenName)
        st.launcherOpen = false
    }

    OsuAnim { id: slide; curve: M.easeEmph; from: 0; to: 0 }
    OsuAnim { id: fade; curve: M.easeStd; from: 0; to: 0 }
    OsuAnim { id: dim; curve: M.easeStd; from: 0; to: 0 }
    OsuAnim { id: heightAnim; curve: M.easeEmph; from: 0; to: 0 }
    OsuAnim { id: winTransition; curve: E.linear; from: 0; to: 0 }
    OsuAnim { id: wallFade; curve: M.easeStd; from: 1; to: 1 }
    OsuAnim { id: caretBlink; curve: E.linear; from: 0; to: 0 }

    onOpenChanged: {
        if (open) {
            hideTimer.stop()
            if (st) st.launcherQuery = ""
            selected = 0
            mode = "apps"
            shown = true
            slide.run(1, 460, M.easeEmph)
            fade.run(1, 220, M.easeStd)
            dim.run(0.5, 320, M.easeStd)
            Qt.callLater(function () { root.forceActiveFocus() })
        } else if (shown) {
            slide.run(0, 320, M.easeEmph)
            fade.run(0, 200, M.easeStd)
            dim.run(0, 240, M.easeStd)
            hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 340; onTriggered: win.shown = false }
    Connections {
        target: win.st
        function onLauncherQueryChanged() { win.selected = 0; winTransition.run(1, 1, E.linear) }
    }
    onSelectedChanged: list.positionViewAtIndex(selected, ListView.Contain)

    Timer {
        interval: 1100
        repeat: true
        running: win.shown && win.mode === "apps"
        onTriggered: caretBlink.run(caretBlink.to > 0.5 ? 0 : 1, 1, E.linear)
    }

    Item {
        id: root
        width: win.width / T.uiScale
        height: win.height / T.uiScale
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }
        focus: true

        // All keyboard input goes through here (the window has exclusive keyboard focus while open)
        Keys.onPressed: function (event) {
            if (win.mode === "wallpapers") {
                if (event.key === Qt.Key_Tab) { win.setMode("apps"); event.accepted = true; return }
                if (event.key === Qt.Key_Left) { win.stepWall(-1); event.accepted = true; return }
                if (event.key === Qt.Key_Right) { win.stepWall(1); event.accepted = true; return }
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { win.applyWall(); event.accepted = true; return }
                if (event.key === Qt.Key_Escape) { win.st.launcherOpen = false; event.accepted = true; return }
                return
            }
            // apps mode
            if (event.key === Qt.Key_Escape) { win.st.launcherOpen = false; event.accepted = true }
            else if (event.key === Qt.Key_Tab) { win.setMode("wallpapers"); event.accepted = true }
            else if (event.key === Qt.Key_Backspace) {
                if (win.query.length > 0) win.st.launcherQuery = win.query.slice(0, -1)
                event.accepted = true
            } else if (event.key === Qt.Key_Down) {
                win.selected = Math.min(win.apps.length - 1, win.selected + 1); event.accepted = true
            } else if (event.key === Qt.Key_Up) {
                win.selected = Math.max(0, win.selected - 1); event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                win.launch(); event.accepted = true
            } else if (event.key === Qt.Key_Space) {
                win.st.launcherQuery += " "; event.accepted = true
            } else if (event.text !== "" && event.text.length === 1 && event.modifiers === Qt.NoModifier
                       && event.text.charCodeAt(0) >= 32) {
                win.st.launcherQuery += event.text
                event.accepted = true
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: dim.value
        }
        MouseArea {
            anchors.fill: parent
            onClicked: { if (win.st) win.st.launcherOpen = false; root.forceActiveFocus() }
        }

        Rectangle {
            id: panel
            width: 620
            height: Math.min(win.mode === "apps" ? 520 : 640, root.height - 10)
            x: Math.round((root.width - width) / 2)
            readonly property real sink: 26
            y: root.height - height + sink + (1 - slide.value) * (height + sink)
            radius: M.radiusL
            color: MeowColors.bg
            border.width: 1
            border.color: MeowColors.border
            opacity: fade.value
            Behavior on height { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }

            // ---- mode tabs ----
            Item {
                id: head
                x: 26
                y: 0
                width: parent.width - 52
                height: 44

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 22
                    Repeater {
                        model: [{ k: "apps", t: "apps" }, { k: "wallpapers", t: "wallpapers" }]
                        delegate: Item {
                            required property var modelData
                            width: tabText.implicitWidth + 6
                            height: 26
                            Text {
                                id: tabText
                                anchors.centerIn: parent
                                text: modelData.t
                                color: win.mode === modelData.k ? MeowColors.accent : MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 12
                            }
                            Rectangle {
                                anchors.bottom: parent.bottom
                                x: 3
                                width: parent.width - 6
                                height: 1
                                color: MeowColors.accent
                                opacity: win.mode === modelData.k ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: 180 } }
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
                    color: MeowColors.muted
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
                color: MeowColors.border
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

                add: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 160; easing.type: Easing.OutCubic }
                }

                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 46

                    readonly property bool hi: index === win.selected || mouse.containsMouse

                    Rectangle {
                        anchors.fill: parent
                        radius: M.radiusXs + 2
                        color: row.hi ? MeowColors.surface2 : MeowColors.surface
                        border.width: 1
                        border.color: row.hi ? MeowColors.accent : MeowColors.border
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Behavior on border.color { ColorAnimation { duration: 180 } }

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
                            color: row.hi ? MeowColors.accent : MeowColors.text
                            elide: Text.ElideRight
                            font.family: M.fontSans
                            font.pixelSize: 15
                        }
                    }
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: 2
                        radius: 1
                        color: MeowColors.accent
                        opacity: row.hi ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 180 } }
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

            // bottom strip: search line with the > prompt and a blinking caret
            Item {
                id: searchBox
                visible: win.mode === "apps"
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                anchors.leftMargin: 26
                anchors.rightMargin: 26
                anchors.bottomMargin: 14
                height: 50

                Text {
                    id: prompt
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: ">"
                    color: MeowColors.accent
                    font.family: M.fontMono
                    font.pixelSize: 17
                    font.bold: true
                }
                Text {
                    id: queryText
                    x: prompt.width + 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.query
                    color: MeowColors.text
                    font.family: M.fontMono
                    font.pixelSize: 16
                }
                Rectangle {
                    id: caret
                    x: queryText.x + queryText.implicitWidth + 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: 20
                    color: MeowColors.accent
                    opacity: win.query === "" ? 1 : (caretBlink.value > 0.5 ? 1 : 0.15)
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                }
                Text {
                    x: prompt.width + 12
                    anchors.verticalCenter: parent.verticalCenter
                    visible: win.query === ""
                    text: "search apps"
                    color: MeowColors.muted
                    font.family: M.fontMono
                    font.pixelSize: 13
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.apps.length + " apps"
                    color: MeowColors.muted
                    font.family: M.fontMono
                    font.pixelSize: 10
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: MeowColors.accent
                    opacity: 0.85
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
                anchors.bottomMargin: 44

                Rectangle {
                    id: previewFrame
                    anchors { left: parent.left; right: parent.right; top: parent.top; bottom: hintRow.top }
                    anchors.bottomMargin: 10
                    radius: M.radiusS
                    color: MeowColors.surface
                    border.width: 1
                    border.color: MeowColors.border
                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: 2
                        source: win.curWall !== "" ? "file://" + win.curWall : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        opacity: wallFade.value
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: wallPane.ws.length === 0
                        text: "no images in the wallpaper folder"
                        color: MeowColors.muted
                        font.family: M.fontMono
                        font.pixelSize: 12
                    }

                    Repeater {
                        model: [{ d: -1, g: "\uf104" }, { d: 1, g: "\uf105" }]
                        delegate: Item {
                            required property var modelData
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: modelData.d < 0 ? parent.left : undefined
                            anchors.right: modelData.d < 0 ? undefined : parent.right
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            width: 36; height: 36
                            Rectangle {
                                anchors.fill: parent
                                radius: M.radiusXs
                                color: MeowColors.bg
                                border.width: 1
                                border.color: arrowMa.containsMouse ? MeowColors.accent : MeowColors.border
                                opacity: arrowMa.containsMouse ? 0.95 : 0.72
                                Behavior on opacity { NumberAnimation { duration: 150 } }
                                Behavior on border.color { ColorAnimation { duration: 150 } }
                            }
                            Text {
                                anchors.centerIn: parent
                                text: modelData.g
                                color: MeowColors.text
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
                        width: parent.width - 250
                        elide: Text.ElideMiddle
                        text: (win.wallIndex + 1) + " / " + wallPane.ws.length + "  ·  " + (win.curWall !== "" ? win.curWall.split("/").pop() : "")
                        color: MeowColors.text
                        font.family: M.fontMono
                        font.pixelSize: 11
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u2190 \u2192  enter apply  ·  " + (win.st && win.st.wallpaperAll ? "all monitors" : "this monitor")
                        color: MeowColors.muted
                        font.family: M.fontMono
                        font.pixelSize: 11
                    }
                }
                readonly property var ws: win.wallList
            }
        }
    }
}
