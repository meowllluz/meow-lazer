import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Settings panel: narrow ink plate sliding in from the left (500 units wide, sidebar + content).
// Every block is a collapsible Group (header row with a chevron, animated height), all controls
// drive real behaviour: wallpapers / avatar via file picker, wallpaper folder, parallax toggles,
// brightness + backend, embedded control center, bar / notifications / quick tile options,
// palette scheme, auto-theme and the matugen template switches.
PanelWindow {
    id: win
    property var st

    readonly property bool open: st ? st.settingsOpen : false
    property bool shown: false
    property string section: "appearance"

    visible: shown
    anchors { top: true; left: true; right: true; bottom: true }
    margins.top: T.barPx
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: st && st.textFocus ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property string screenName: screen ? screen.name : ""
    function cmdOf(k) {
        if (!win.st) return ""
        if (k === "lock") return win.st.cmdLock
        if (k === "sleep") return win.st.cmdSleep
        if (k === "logout") return win.st.cmdLogout
        if (k === "reboot") return win.st.cmdReboot
        return win.st.cmdPoweroff
    }
    readonly property var sections: [
        { k: "appearance", t: "appearance" },
        { k: "system", t: "system" },
        { k: "shell", t: "shell" },
        { k: "theme", t: "theme" }
    ]
    readonly property real contentWidth: 334

    OsuAnim { id: slide; curve: M.easeEmph; from: 0; to: 0 }
    OsuAnim { id: fade; curve: M.easeStd; from: 0; to: 0 }
    OsuAnim { id: dim; curve: M.easeStd; from: 0; to: 0 }
    OsuAnim { id: pageFade; curve: M.easeStd; from: 1; to: 1 }

    onOpenChanged: {
        if (open) {
            hideTimer.stop()
            section = "appearance"
            shown = true
            slide.run(1, 420, M.easeEmph)
            fade.run(1, 220, M.easeStd)
            dim.run(0.5, 300, M.easeStd)
            if (win.st) win.st.refreshWallpapers()
        } else if (shown) {
            slide.run(0, 340, M.easeEmph)
            fade.run(0, 200, M.easeStd)
            dim.run(0, 240, M.easeStd)
            hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 360; onTriggered: win.shown = false }
    onShownChanged: if (!shown && win.st) win.st.ccPanel = ""
    onSectionChanged: pageFade.run(0.3, 1, 1)

    // ---------------- building blocks ----------------
    component Group: Item {
        id: grp
        property string title: ""
        property bool open: true
        default property alias content: col.data
        width: win.contentWidth

        Rectangle {
            id: head
            width: parent.width
            height: 34
            color: "transparent"
            // hover: accent tick + faint accent wash, title slides in a bit and turns accent
            Rectangle {
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 14
                radius: 1
                color: MeowColors.accent
                opacity: headMa.containsMouse ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
            Rectangle {
                anchors.fill: parent
                radius: M.radiusXs
                color: MeowColors.accentFill
                opacity: headMa.containsMouse ? 0.07 : 0
                Behavior on opacity { NumberAnimation { duration: 160 } }
            }
            Text {
                x: headMa.containsMouse ? 12 : 2
                anchors.verticalCenter: parent.verticalCenter
                text: grp.title
                color: headMa.containsMouse ? MeowColors.accent : MeowColors.text
                font.family: M.fontSans
                font.pixelSize: 15
                font.weight: Font.Medium
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 150 } }
            }
            Text {
                id: chev
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf078"
                color: headMa.containsMouse ? MeowColors.accent : MeowColors.muted
                font.family: T.iconFamily
                font.pixelSize: 11
                rotation: grp.open ? 0 : -90
                Behavior on rotation { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 150 } }
            }
            MouseArea {
                id: headMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: grp.open = !grp.open
            }
        }
        Rectangle {
            x: 0
            y: head.height
            width: parent.width
            height: 1
            color: MeowColors.border
            opacity: 0.6
        }

        OsuAnim { id: innerAnim; curve: M.easeEmph; from: 1; to: 1 }
        onOpenChanged: innerAnim.run(open ? 1 : 0, open ? 300 : 220, M.easeEmph)
        Component.onCompleted: innerAnim.jump(open ? 1 : 0)

        Item {
            id: clipBox
            y: head.height + 9
            width: parent.width
            clip: true
            height: innerAnim.value * col.implicitHeight
            Column {
                id: col
                width: parent.width
                spacing: 8
            }
        }
        height: head.height + 9 + clipBox.height + 10
    }
    component RowToggle: Item {
        id: row
        property string label: ""
        property string desc: ""
        property bool checked: false
        signal toggled()
        width: win.contentWidth
        height: desc === "" ? 30 : 40
        Text {
            x: 2
            y: 0
            text: row.label
            color: MeowColors.text
            font.family: M.fontSans
            font.pixelSize: 14
        }
        Text {
            x: 2
            y: 20
            width: parent.width - 56
            visible: row.desc !== ""
            text: row.desc
            color: MeowColors.muted
            font.family: M.fontMono
            font.pixelSize: 9
            elide: Text.ElideRight
        }
        MeowToggle {
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            checked: row.checked
            onToggled: row.toggled()
        }
    }
    component RowSlider: Item {
        id: srow
        property string label: ""
        property real value: 50
        property real from: 0
        property real to: 100
        property string unit: ""
        signal moved(real v)
        width: win.contentWidth
        height: 34
        Text {
            x: 2
            anchors.verticalCenter: parent.verticalCenter
            width: 120
            text: srow.label
            color: MeowColors.text
            font.family: M.fontSans
            font.pixelSize: 14
            elide: Text.ElideRight
        }
        MeowSlider {
            anchors.left: parent.left
            anchors.leftMargin: 126
            anchors.right: parent.right
            anchors.rightMargin: 46
            anchors.verticalCenter: parent.verticalCenter
            value: srow.value
            from: srow.from
            to: srow.to
            onMoved: function (v) { srow.moved(v) }
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            horizontalAlignment: Text.AlignRight
            text: Math.round(srow.value) + srow.unit
            color: MeowColors.accent
            font.family: M.fontMono
            font.pixelSize: 10
        }
    }
    component Chip: Rectangle {
        id: chip
        property string label: ""
        property bool selected: false
        signal clicked()
        width: chipText.implicitWidth + 20
        height: 26
        radius: M.radiusXs
        color: chip.selected ? M.a(MeowColors.accentFill, 0.22) : (chipMa.containsMouse ? MeowColors.surface2 : MeowColors.surface)
        border.width: 1
        border.color: chip.selected ? MeowColors.accent : MeowColors.border
        Behavior on color { ColorAnimation { duration: 140 } }
        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: chip.selected ? MeowColors.accent : MeowColors.text
            font.family: M.fontMono
            font.pixelSize: 10
        }
        MouseArea {
            id: chipMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }
    component ActionButton: Rectangle {
        id: btn
        property string label: ""
        signal clicked()
        width: btnText.implicitWidth + 26
        height: 28
        radius: M.radiusXs
        color: btnMa.containsMouse ? MeowColors.surface2 : MeowColors.surface
        border.width: 1
        border.color: btnMa.containsMouse ? MeowColors.accent : MeowColors.border
        Behavior on border.color { ColorAnimation { duration: 140 } }
        Text {
            id: btnText
            anchors.centerIn: parent
            text: btn.label
            color: btnMa.containsMouse ? MeowColors.accent : MeowColors.text
            font.family: M.fontMono
            font.pixelSize: 10
        }
        MouseArea {
            id: btnMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    component SectionHead: Item {
        property string label: ""
        width: win.contentWidth
        height: 30
        Text {
            x: 0
            y: 0
            text: label
            color: MeowColors.accent
            font.family: M.fontMono
            font.pixelSize: 11
            font.letterSpacing: 2.5
        }
        Rectangle {
            x: 0
            y: 24
            width: parent.width
            height: 1
            color: MeowColors.border
        }
    }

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
            onClicked: if (win.st) win.st.settingsOpen = false
        }

        Rectangle {
            id: panel
            width: 500
            height: root.height
            x: -width + width * slide.value
            color: MeowColors.bg
            opacity: fade.value

            MouseArea { anchors.fill: parent }   // clicks on the panel body never close the drawer

            Rectangle {
                anchors.right: parent.right
                width: 1
                height: parent.height
                color: MeowColors.border
            }

            // ---- sidebar ----
            Column {
                id: side
                x: 0
                y: 18
                width: 118
                Repeater {
                    model: win.sections
                    delegate: Item {
                        id: sideRow
                        required property var modelData
                        width: 118
                        height: 34
                        readonly property bool active: win.section === modelData.k
                        Rectangle {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            radius: M.radiusXs
                            color: MeowColors.surface2
                            opacity: sideMouse.containsMouse && !sideRow.active ? 0.7 : 0
                            Behavior on opacity { NumberAnimation { duration: 140 } }
                        }
                        Rectangle {
                            x: 0
                            anchors.verticalCenter: parent.verticalCenter
                            width: 2
                            height: 16
                            color: MeowColors.accent
                            opacity: sideRow.active ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                        }
                        Text {
                            x: 18
                            anchors.verticalCenter: parent.verticalCenter
                            text: sideRow.modelData.t
                            color: sideRow.active ? MeowColors.accent : MeowColors.text
                            font.family: M.fontMono
                            font.pixelSize: 11
                        }
                        MouseArea {
                            id: sideMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.section = sideRow.modelData.k
                        }
                    }
                }
            }

            // ---- content ----
            Flickable {
                id: flick
                x: 118
                width: parent.width - 118
                height: parent.height
                contentHeight: content.implicitHeight + 60
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: content
                    x: 24
                    y: 20
                    width: win.contentWidth
                    spacing: 6
                    opacity: pageFade.value

                    // =================== appearance ===================
                    Column {
                        visible: win.section === "appearance"
                        width: parent.width
                        spacing: 6
                        SectionHead { label: "appearance" }

                        Group {
                            title: "wallpaper"
                            open: true
                            Flickable {
                                id: wpFlick
                                width: parent.width
                                height: Math.min(wpFlow.implicitHeight, 202)
                                contentHeight: wpFlow.implicitHeight
                                clip: true
                                interactive: contentHeight > height
                                boundsBehavior: Flickable.StopAtBounds
                                Flow {
                                    id: wpFlow
                                    width: wpFlick.width
                                    spacing: 6
                                    Repeater {
                                        model: win.st ? win.st.wallpapers : []
                                        delegate: Rectangle {
                                            id: wpThumb
                                            required property var modelData
                                            readonly property bool cur: win.st ? win.st.wallpaperFor(win.screenName) === modelData : false
                                            width: 107
                                            height: 62
                                            radius: M.radiusXs
                                            color: MeowColors.surface
                                            border.width: 1
                                            border.color: cur ? MeowColors.accent : MeowColors.border
                                            clip: true
                                            Image {
                                                anchors.fill: parent
                                                anchors.margins: 1
                                                source: "file://" + wpThumb.modelData
                                                sourceSize: Qt.size(240, 140)
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                cache: true
                                                opacity: 0.85 + (wpThumb.cur ? 0.15 : (wpMa.containsMouse ? 0.15 : 0))
                                                Behavior on opacity { NumberAnimation { duration: 150 } }
                                            }
                                            MouseArea {
                                                id: wpMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: win.st.applyWallpaper(wpThumb.modelData, win.st.wallpaperAll, win.screenName)
                                            }
                                        }
                                    }
                                    Text {
                                        visible: win.st ? win.st.wallpapers.length === 0 : true
                                        text: "no images in the wallpaper folder"
                                        color: MeowColors.muted
                                        font.family: M.fontMono
                                        font.pixelSize: 10
                                    }
                                }
                            }
                            Row {
                                spacing: 8
                                ActionButton {
                                    label: "folder: " + (win.st ? win.st.wallpaperDirLabel : "")
                                    onClicked: {
                                        win.pickerMode = "dir"
                                        win.pickerTarget = "wallpaperDir"
                                        picker.openAt(win.st ? win.st.wallpaperDirPath : "")
                                    }
                                }
                            }
                        }

                        Group {
                            title: "avatar"
                            open: false
                            Row {
                                spacing: 10
                                RoundImage {
                                    width: 44
                                    height: 44
                                    corner: 22
                                    src: win.st && win.st.avatar !== "" ? "file://" + win.st.avatar : ""
                                    sourceSize: 88
                                }
                                Column {
                                    spacing: 6
                                    Text {
                                        text: win.st && win.st.avatar !== "" ? win.st.avatar.split("/").pop() : "no avatar"
                                        color: MeowColors.muted
                                        font.family: M.fontMono
                                        font.pixelSize: 10
                                        width: 200
                                        elide: Text.ElideMiddle
                                    }
                                    Row {
                                        spacing: 8
                                        ActionButton {
                                            label: "choose file"
                                            onClicked: {
                                                win.pickerMode = "file"
                                                win.pickerTarget = "avatar"
                                                picker.openAt(win.st && win.st.avatar !== "" ? win.st.avatar.slice(0, win.st.avatar.lastIndexOf("/")) : "")
                                            }
                                        }
                                        ActionButton {
                                            label: "clear"
                                            visible: win.st ? win.st.avatar !== "" : false
                                            onClicked: win.st.setAvatar("")
                                        }
                                    }
                                }
                            }
                        }

                        Group {
                            title: "wallpaper motion"
                            open: false
                            RowToggle {
                                label: "osu-style parallax"
                                desc: "1.02 zoom + the wallpaper follows the cursor, panels push it sideways"
                                checked: win.st ? win.st.wallpaperMotion : false
                                onToggled: win.st.setWallpaperMotion(!win.st.wallpaperMotion)
                            }
                            RowToggle {
                                label: "switch animation"
                                desc: "the new wallpaper slides in over the old one from a random side"
                                checked: win.st ? win.st.wallAnim : true
                                onToggled: win.st.setWallAnim(!win.st.wallAnim)
                            }
                            RowToggle {
                                label: "apply to all monitors"
                                desc: "off: every monitor remembers its own wallpaper (picker applies to this screen)"
                                checked: win.st ? win.st.wallpaperAll : true
                                onToggled: win.st.setWallpaperAll(!win.st.wallpaperAll)
                            }
                        }

                        Group {
                            title: "brightness"
                            open: false
                            RowSlider {
                                label: "level"
                                from: 5
                                to: 100
                                unit: "%"
                                value: win.st ? win.st.brightness : 100
                                onMoved: function (v) { win.st.setBrightness(v) }
                            }
                            Text {
                                text: "backend (active: " + (win.st ? win.st.effectiveBrightnessBackend : "?") + ")"
                                color: MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 10
                            }
                            Flow {
                                width: parent.width
                                spacing: 6
                                Repeater {
                                    model: ["auto", "ddc", "backlight", "dim"]
                                    delegate: Chip {
                                        required property var modelData
                                        label: modelData
                                        selected: win.st ? win.st.brightnessBackend === modelData : false
                                        onClicked: win.st.setBrightnessBackend(modelData)
                                    }
                                }
                            }
                        }
                    }

                    // =================== system ===================
                    Column {
                        visible: win.section === "system"
                        width: parent.width
                        spacing: 6
                        SectionHead { label: "system" }

                        Group {
                            title: "power"
                            open: true
                            Text {
                                width: parent.width
                                text: "command per action; empty = built-in (lock screen, log out)"
                                color: MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 9
                            }
                            Repeater {
                                model: [
                                    { k: "lock", label: "lock", ph: "built-in lock screen" },
                                    { k: "sleep", label: "sleep", ph: "systemctl suspend" },
                                    { k: "logout", label: "log out", ph: "built-in log out" },
                                    { k: "reboot", label: "reboot", ph: "systemctl reboot" },
                                    { k: "poweroff", label: "power off", ph: "systemctl poweroff" }
                                ]
                                delegate: Item {
                                    id: pRow
                                    required property var modelData
                                    width: win.contentWidth
                                    height: 32
                                    Text {
                                        x: 2
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 76
                                        text: pRow.modelData.label
                                        color: MeowColors.text
                                        font.family: M.fontSans
                                        font.pixelSize: 13
                                    }
                                    Rectangle {
                                        x: 82
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - 82 - 58
                                        height: 26
                                        radius: M.radiusXs
                                        color: MeowColors.surface
                                        border.width: 1
                                        border.color: cmdIn.activeFocus ? MeowColors.accent : MeowColors.border
                                        TextInput {
                                            id: cmdIn
                                            property string key: pRow.modelData.k
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            verticalAlignment: TextInput.AlignVCenter
                                            text: win.cmdOf(key)
                                            color: MeowColors.text
                                            font.family: M.fontMono
                                            font.pixelSize: 10
                                            selectionColor: M.a(MeowColors.accentFill, 0.5)
                                            clip: true
                                            onEditingFinished: win.st.setCmd(key, text)
                                            onActiveFocusChanged: if (win.st) win.st.textFocus = activeFocus
                                            Keys.onReturnPressed: { win.st.setCmd(key, text); win.st.textFocus = false }
                                        }
                                        Text {
                                            anchors.left: parent.left
                                            anchors.leftMargin: 8
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: cmdIn.text === ""
                                            text: pRow.modelData.ph
                                            color: MeowColors.muted
                                            font.family: M.fontMono
                                            font.pixelSize: 10
                                        }
                                    }
                                    Chip {
                                        anchors.right: parent.right
                                        anchors.rightMargin: 2
                                        anchors.verticalCenter: parent.verticalCenter
                                        label: "run"
                                        onClicked: win.st.runPower(pRow.modelData.k)
                                    }
                                }
                            }
                        }

                        Group {
                            title: "power mode"
                            open: true
                            Text {
                                text: "active: " + (win.st ? win.st.powerProfile : "?")
                                color: MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 10
                            }
                            Row {
                                spacing: 6
                                Repeater {
                                    model: ["power-saver", "balanced", "performance"]
                                    delegate: Chip {
                                        required property var modelData
                                        label: modelData
                                        selected: win.st ? win.st.powerProfile === modelData : false
                                        onClicked: win.st.setPowerProfile(modelData)
                                    }
                                }
                            }
                        }

                        Group {
                            title: "network"
                            open: true
                            Text {
                                width: parent.width
                                text: "wi-fi and bluetooth: connect, disconnect, rescan, pair new devices"
                                color: MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 9
                            }
                            NetSettings {
                                st: win.st
                            }
                        }
                    }

                    // =================== shell ===================
                    Column {
                        visible: win.section === "shell"
                        width: parent.width
                        spacing: 6
                        SectionHead { label: "shell" }

                        Group {
                            title: "bar"
                            open: true
                            RowToggle {
                                label: "clock seconds"
                                desc: "HH:mm:ss instead of HH:mm"
                                checked: win.st ? win.st.clockSeconds : true
                                onToggled: win.st.setClockSeconds(!win.st.clockSeconds)
                            }
                            RowToggle {
                                label: "system counters"
                                desc: "ram, cpu, gpu temperature and vram"
                                checked: win.st ? win.st.showStats : true
                                onToggled: win.st.setShowStats(!win.st.showStats)
                            }
                            Rectangle {
                                width: parent.width
                                height: 32
                                radius: M.radiusXs
                                color: MeowColors.surface
                                border.width: 1
                                border.color: prefixInput.activeFocus ? MeowColors.accent : MeowColors.border
                                Text {
                                    x: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "user prefix"
                                    color: MeowColors.muted
                                    font.family: M.fontMono
                                    font.pixelSize: 10
                                }
                                TextInput {
                                    id: prefixInput
                                    x: 92
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 102
                                    text: win.st ? win.st.userPrefix : ""
                                    color: MeowColors.text
                                    font.family: M.fontMono
                                    font.pixelSize: 12
                                    selectionColor: M.a(MeowColors.accentFill, 0.5)
                                    clip: true
                                    onEditingFinished: win.st.setUserPrefix(text)
                                    onActiveFocusChanged: if (win.st) win.st.textFocus = activeFocus
                                    Keys.onReturnPressed: { win.st.setUserPrefix(text); win.st.textFocus = false }
                                }
                            }
                            Text {
                                text: "wlr layer of the bar"
                                color: MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 10
                            }
                            Row {
                                spacing: 6
                                Repeater {
                                    model: ["top", "overlay"]
                                    delegate: Chip {
                                        required property var modelData
                                        label: modelData
                                        selected: win.st ? win.st.barLayer === modelData : false
                                        onClicked: win.st.setBarLayer(modelData)
                                    }
                                }
                            }
                        }

                        Group {
                            title: "osd"
                            open: true
                            RowToggle {
                                label: "layout osd"
                                desc: "shows us / ru when the keyboard layout changes"
                                checked: win.st ? win.st.osdLayout : true
                                onToggled: win.st.setOsdLayout(!win.st.osdLayout)
                            }
                        }

                        Group {
                            title: "launcher"
                            open: false
                            Text {
                                text: "look of the apps list"
                                color: MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 10
                            }
                            Row {
                                spacing: 6
                                Repeater {
                                    model: [{ k: "list", t: "list" }, { k: "grid", t: "icon grid" }]
                                    delegate: Chip {
                                        required property var modelData
                                        label: modelData.t
                                        selected: win.st ? win.st.launcherView === modelData.k : false
                                        onClicked: win.st.setLauncherView(modelData.k)
                                    }
                                }
                            }
                        }

                        Group {
                            title: "desktop widgets"
                            open: false
                            RowToggle {
                                label: "lock widgets"
                                desc: "clock and visualizer cannot be dragged on the desktop"
                                checked: win.st ? win.st.widgetsLocked : false
                                onToggled: win.st.setWidgetsLocked(!win.st.widgetsLocked)
                            }
                            RowToggle {
                                label: "audio visualizer"
                                desc: "cava bars on the wallpaper (Bottom layer)"
                                checked: win.st ? win.st.visEnabled : false
                                onToggled: win.st.setVisEnabled(!win.st.visEnabled)
                            }
                            Text {
                                text: "visualizer style"
                                color: MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 10
                            }
                            Row {
                                spacing: 6
                                Repeater {
                                    model: [{ k: "bars", t: "bars" }, { k: "dots", t: "dots" }, { k: "blocks", t: "blocks" }]
                                    delegate: Chip {
                                        required property var modelData
                                        label: modelData.t
                                        selected: win.st ? win.st.visMode === modelData.k : false
                                        onClicked: win.st.setVisMode(modelData.k)
                                    }
                                }
                            }
                            RowSlider {
                                label: "bars"
                                from: 8
                                to: 96
                                unit: ""
                                value: win.st ? win.st.visBars : 32
                                onMoved: function (v) { win.st.setVisBars(v) }
                            }
                            RowSlider {
                                label: "width"
                                from: 100
                                to: 900
                                unit: "px"
                                value: win.st ? win.st.visWidth : 320
                                onMoved: function (v) { win.st.setVisWidth(v) }
                            }
                            RowSlider {
                                label: "bar height"
                                from: 8
                                to: 200
                                unit: "px"
                                value: win.st ? win.st.visHeight : 48
                                onMoved: function (v) { win.st.setVisHeight(v) }
                            }
                            RowSlider {
                                label: "gravity"
                                from: 5
                                to: 100
                                unit: ""
                                value: win.st ? win.st.visGravity : 35
                                onMoved: function (v) { win.st.setVisGravity(v) }
                            }
                            RowSlider {
                                label: "bounce"
                                from: 10
                                to: 200
                                unit: "%"
                                value: win.st ? win.st.visBounce : 100
                                onMoved: function (v) { win.st.setVisBounce(v) }
                            }
                            Row {
                                spacing: 6
                                Repeater {
                                    model: ["accent", "text", "muted"]
                                    delegate: Chip {
                                        required property var modelData
                                        label: modelData
                                        selected: win.st ? win.st.visRole === modelData : false
                                        onClicked: win.st.setVisRole(modelData)
                                    }
                                }
                            }
                            RowSlider {
                                label: "x"
                                from: 0
                                to: 2560
                                unit: ""
                                value: win.st ? win.st.visX : 160
                                onMoved: function (v) { win.st.moveVis(v, win.st.visY) }
                            }
                            RowSlider {
                                label: "y"
                                from: 0
                                to: 1440
                                unit: ""
                                value: win.st ? win.st.visY : 240
                                onMoved: function (v) { win.st.moveVis(win.st.visX, v) }
                            }

                            // --- desktop clock (same dropdown as the visualizer) ---
                            RowToggle {
                                label: "show on the desktop"
                                desc: "text block on the wallpaper; drag it on the desktop to place"
                                checked: win.st ? win.st.clockEnabled : false
                                onToggled: win.st.setClockEnabled(!win.st.clockEnabled)
                            }
                            Rectangle {
                                width: parent.width
                                height: 32
                                radius: M.radiusXs
                                color: MeowColors.surface
                                border.width: 1
                                border.color: fmtInput.activeFocus ? MeowColors.accent : MeowColors.border
                                Text {
                                    x: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "format"
                                    color: MeowColors.muted
                                    font.family: M.fontMono
                                    font.pixelSize: 10
                                }
                                TextInput {
                                    id: fmtInput
                                    x: 62
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 72
                                    text: win.st ? win.st.clockFormat : ""
                                    color: MeowColors.text
                                    font.family: M.fontMono
                                    font.pixelSize: 12
                                    selectionColor: M.a(MeowColors.accentFill, 0.5)
                                    clip: true
                                    onEditingFinished: win.st.setClockFormat(text)
                                    onActiveFocusChanged: if (win.st) win.st.textFocus = activeFocus
                                    Keys.onReturnPressed: { win.st.setClockFormat(text); win.st.textFocus = false }
                                }
                            }
                            Text {
                                text: "date tokens like Qt.formatDateTime: HH:mm, dddd, MMMM d, yyyy"
                                color: MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 9
                            }
                            Flow {
                                width: parent.width
                                spacing: 6
                                Repeater {
                                    model: ["Google Sans", "Google Sans Display", "Google Sans Code", "Adwaita Sans", "0xProto Nerd Font"]
                                    delegate: Chip {
                                        required property var modelData
                                        label: modelData === "0xProto Nerd Font" ? "0xProto" : modelData.replace("Google Sans", "G Sans")
                                        selected: win.st ? win.st.clockFont === modelData : false
                                        onClicked: win.st.setClockFont(modelData)
                                    }
                                }
                            }
                            Row {
                                spacing: 6
                                Repeater {
                                    model: ["text", "accent", "muted"]
                                    delegate: Chip {
                                        required property var modelData
                                        label: modelData
                                        selected: win.st ? win.st.clockRole === modelData : false
                                        onClicked: win.st.setClockRole(modelData)
                                    }
                                }
                            }
                            RowSlider {
                                label: "size"
                                from: 16
                                to: 220
                                unit: "px"
                                value: win.st ? win.st.clockSize : 72
                                onMoved: function (v) { win.st.setClockSize(v) }
                            }
                            RowSlider {
                                label: "x"
                                from: 0
                                to: 2560
                                unit: ""
                                value: win.st ? win.st.clockX : 120
                                onMoved: function (v) { win.st.moveClock(v, win.st.clockY) }
                            }
                            RowSlider {
                                label: "y"
                                from: 0
                                to: 1440
                                unit: ""
                                value: win.st ? win.st.clockY : 120
                                onMoved: function (v) { win.st.moveClock(win.st.clockX, v) }
                            }
                        }

                        Group {
                            title: "hot corners"
                            open: false
                            RowToggle {
                                label: "hot corners"
                                desc: "pointer in the top-left corner opens settings, top-right opens notifications"
                                checked: win.st ? win.st.hotCorners : false
                                onToggled: win.st.setHotCorners(!win.st.hotCorners)
                            }
                        }

                        Group {
                            title: "notifications"
                            open: false
                            RowToggle {
                                label: "mute (no toasts)"
                                desc: "notifications are collected in the panel instead of popping up"
                                checked: win.st ? win.st.dnd : false
                                onToggled: win.st.setDnd(!win.st.dnd)
                            }
                            RowSlider {
                                label: "toast time"
                                from: 1000
                                to: 10000
                                unit: "ms"
                                value: win.st ? win.st.toastMs : 2500
                                onMoved: function (v) { win.st.setToastMs(v) }
                            }
                        }

                    }

                    // =================== theme ===================
                    Column {
                        visible: win.section === "theme"
                        width: parent.width
                        spacing: 6
                        SectionHead { label: "theme" }

                        Group {
                            title: "palette"
                            open: true
                            RowToggle {
                                label: "matugen theme"
                                desc: "on: colours from the wallpaper. off: the DESIGN.md palette"
                                checked: win.st ? win.st.themeEnabled : false
                                onToggled: win.st.setThemeEnabled(!win.st.themeEnabled)
                            }
                            RowToggle {
                                label: "auto-apply on wallpaper change"
                                desc: "re-run matugen when a wallpaper is picked"
                                checked: win.st ? win.st.autoTheme : true
                                onToggled: win.st.setAutoTheme(!win.st.autoTheme)
                            }
                            Flow {
                                width: parent.width
                                spacing: 6
                                Repeater {
                                    model: win.st ? win.st.schemes : []
                                    delegate: Chip {
                                        required property var modelData
                                        label: modelData.t
                                        selected: win.st ? win.st.scheme === modelData.k : false
                                        onClicked: win.st.setScheme(modelData.k)
                                    }
                                }
                            }
                        }

                        Group {
                            title: "matugen templates"
                            open: true
                            Repeater {
                                model: win.st ? win.st.templateList : []
                                delegate: RowToggle {
                                    required property var modelData
                                    width: 330
                                    label: modelData.label
                                    desc: modelData.out !== "" ? "~/" + modelData.out : "vault found automatically"
                                    checked: win.st ? win.st.cfg[modelData.key] === true : false
                                    onToggled: win.st.toggleTemplate(modelData.key)
                                }
                            }
                            Row {
                                spacing: 8
                                ActionButton {
                                    label: "apply theme"
                                    onClicked: win.st.applyTheme()
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: win.st ? win.st.themeStatus : ""
                                    color: MeowColors.muted
                                    font.family: M.fontMono
                                    font.pixelSize: 10
                                }
                            }
                            Text {
                                width: parent.width
                                text: "source: " + (win.st && win.st.source === "color" ? "colour " + win.st.color : (win.st ? win.st.wallpaper.split("/").pop() : ""))
                                color: MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 10
                                elide: Text.ElideMiddle
                            }
                        }
                    }
                }
            }

            // ---- file picker (avatar file / wallpaper folder) ----
            FilePicker {
                id: picker
                mode: win.pickerMode
                title: win.pickerTarget === "avatar" ? "avatar image" : "wallpaper folder"
                onPicked: function (path) {
                    if (win.pickerTarget === "avatar") win.st.setAvatar(path)
                    else if (win.pickerTarget === "wallpaperDir") win.st.setWallpaperDir(path)
                }
            }
        }
    }

    property string pickerMode: "file"
    property string pickerTarget: ""
}
