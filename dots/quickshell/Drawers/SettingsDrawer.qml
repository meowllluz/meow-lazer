import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"

// Settings panel: slides in from the left edge, ink plate with a hairline right border,
// line-art sidebar (appearance / system / shell / theme) + scrollable content.
// Everything here is wired to real behaviour: wallpapers and avatar are picked from real files,
// "system" embeds the same control center as the notifications panel footer, "shell" changes
// real shell options, "theme" drives the matugen pipeline.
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
    WlrLayershell.namespace: "dots-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property string screenName: screen ? screen.name : ""
    readonly property var sections: [
        { k: "appearance", t: "appearance" },
        { k: "system", t: "system" },
        { k: "shell", t: "shell" },
        { k: "theme", t: "theme" }
    ]
    readonly property var quickGlyphs: [
        { g: "\uf0e7" }, { g: "\uf005" }, { g: "\uf004" },
        { g: "\uf001" }, { g: "\uf075a" }, { g: "\uf023" }
    ]

    OsuAnim { id: slide; curve: M.easeEmph; from: 0; to: 0 }
    OsuAnim { id: fade; curve: M.easeStd; from: 0; to: 0 }
    OsuAnim { id: dim; curve: M.easeStd; from: 0; to: 0 }

    onOpenChanged: {
        if (open) {
            hideTimer.stop()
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

    // ---- small building blocks ---------------------------------------------------------
    component SectionLabel: Text {
        text: "section"
        color: M.muted
        font.family: M.fontMono
        font.pixelSize: 11
        font.letterSpacing: 1.2
    }
    component RowToggle: Item {
        id: row
        property string label: ""
        property string desc: ""
        property bool checked: false
        signal toggled()
        width: 440
        height: 44
        Text {
            x: 0
            y: 2
            text: row.label
            color: M.text
            font.family: M.fontSans
            font.pixelSize: 15
        }
        Text {
            x: 0
            y: 24
            width: parent.width - 60
            text: row.desc
            color: M.muted
            font.family: M.fontMono
            font.pixelSize: 10
            elide: Text.ElideRight
        }
        MeowToggle {
            anchors.right: parent.right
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
        width: 440
        height: 44
        Text {
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            text: srow.label
            color: M.text
            font.family: M.fontSans
            font.pixelSize: 15
        }
        MeowSlider {
            anchors.right: parent.right
            anchors.rightMargin: 56
            anchors.verticalCenter: parent.verticalCenter
            width: 180
            value: srow.value
            from: srow.from
            to: srow.to
            onMoved: function (v) { srow.moved(v) }
        }
        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 48
            horizontalAlignment: Text.AlignRight
            text: Math.round(srow.value) + srow.unit
            color: M.accent
            font.family: M.fontMono
            font.pixelSize: 11
        }
    }
    component Hair: Rectangle {
        width: 440
        height: 1
        color: M.border
    }
    component ActionButton: Rectangle {
        id: btn
        property string label: ""
        signal clicked()
        width: btnText.implicitWidth + 32
        height: 32
        radius: M.radiusXs
        color: btnMa.containsMouse ? M.surface2 : M.surface
        border.width: 1
        border.color: btnMa.containsMouse ? M.accent : M.border
        Text {
            id: btnText
            anchors.centerIn: parent
            text: btn.label
            color: btnMa.containsMouse ? M.accent : M.text
            font.family: M.fontMono
            font.pixelSize: 11
        }
        MouseArea {
            id: btnMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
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
            width: 660
            height: root.height
            x: -width + width * slide.value
            color: M.bg
            opacity: fade.value

            Rectangle {
                anchors.right: parent.right
                width: 1
                height: parent.height
                color: M.border
            }

            // ---- sidebar ----
            Item {
                id: side
                width: 150
                height: parent.height
                Column {
                    x: 0
                    y: 20
                    width: parent.width
                    Repeater {
                        model: win.sections
                        delegate: Item {
                            id: sideRow
                            required property var modelData
                            width: side.width
                            height: 36
                            readonly property bool active: win.section === modelData.k
                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                radius: M.radiusXs
                                color: M.surface2
                                opacity: sideMouse.containsMouse && !sideRow.active ? 0.7 : 0
                            }
                            Rectangle {
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: 16
                                color: M.accent
                                visible: sideRow.active
                            }
                            Text {
                                x: 22
                                anchors.verticalCenter: parent.verticalCenter
                                text: sideRow.modelData.t
                                color: sideRow.active ? M.accent : M.text
                                font.family: M.fontMono
                                font.pixelSize: 12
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
            }

            // ---- content ----
            Flickable {
                id: flick
                x: 150
                width: parent.width - 150
                height: parent.height
                contentHeight: content.implicitHeight + 48
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: content
                    x: 28
                    y: 24
                    width: 440
                    spacing: 12

                    // =================== appearance ===================
                    Column {
                        visible: win.section === "appearance"
                        width: parent.width
                        spacing: 10

                        SectionLabel { text: "wallpaper" }
                        Flow {
                            width: parent.width
                            spacing: 8
                            Repeater {
                                model: win.st ? win.st.wallpapers : []
                                delegate: Rectangle {
                                    id: wpThumb
                                    required property var modelData
                                    readonly property bool cur: win.st ? win.st.wallpaperFor(win.screenName) === modelData : false
                                    width: 140
                                    height: 80
                                    radius: M.radiusXs
                                    color: M.surface
                                    border.width: 1
                                    border.color: cur ? M.accent : M.border
                                    clip: true
                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        source: "file://" + wpThumb.modelData
                                        sourceSize: Qt.size(280, 160)
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.st.applyWallpaper(wpThumb.modelData, win.st.wallpaperAll, win.screenName)
                                    }
                                }
                            }
                            Text {
                                visible: win.st ? win.st.wallpapers.length === 0 : true
                                text: "no images in ~/Pictures"
                                color: M.muted
                                font.family: M.fontMono
                                font.pixelSize: 11
                            }
                        }

                        Hair { width: 440 }

                        SectionLabel { text: "avatar" }
                        Flow {
                            width: parent.width
                            spacing: 6
                            // "none" tile: back to the plain glyph
                            Rectangle {
                                width: 56; height: 56
                                radius: M.radiusXs
                                color: M.surface
                                border.width: 1
                                border.color: win.st && win.st.avatar === "" ? M.accent : M.border
                                Text {
                                    anchors.centerIn: parent
                                    text: "\uf00d"
                                    color: M.muted
                                    font.family: T.iconFamily
                                    font.pixelSize: 14
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.st.setAvatar("")
                                }
                            }
                            Repeater {
                                model: win.st ? win.st.wallpapers : []
                                delegate: Rectangle {
                                    id: avThumb
                                    required property var modelData
                                    readonly property bool cur: win.st ? win.st.avatar === modelData : false
                                    width: 56
                                    height: 56
                                    radius: M.radiusXs
                                    color: M.surface
                                    border.width: 1
                                    border.color: cur ? M.accent : M.border
                                    clip: true
                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        source: "file://" + avThumb.modelData
                                        sourceSize: Qt.size(112, 112)
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.st.setAvatar(avThumb.modelData)
                                    }
                                }
                            }
                        }

                        Hair { width: 440 }

                        SectionLabel { text: "wallpaper motion" }
                        RowToggle {
                            label: "osu-style parallax"
                            desc: "slight zoom (1.02) and the wallpaper follows the cursor; panels push it sideways"
                            checked: win.st ? win.st.wallpaperMotion : false
                            onToggled: win.st.setWallpaperMotion(!win.st.wallpaperMotion)
                        }
                        RowToggle {
                            label: "apply wallpapers to all monitors"
                            desc: "off: every monitor remembers its own wallpaper (picker applies to this screen)"
                            checked: win.st ? win.st.wallpaperAll : true
                            onToggled: win.st.setWallpaperAll(!win.st.wallpaperAll)
                        }

                        Hair { width: 440 }

                        SectionLabel { text: "brightness" }
                        RowSlider {
                            label: "screen brightness"
                            from: 5
                            to: 100
                            unit: "%"
                            value: win.st ? win.st.brightness : 100
                            onMoved: function (v) { win.st.setBrightness(v) }
                        }
                        Text {
                            width: parent.width
                            text: "software dim layer (this desktop has no backlight device)"
                            color: M.muted
                            font.family: M.fontMono
                            font.pixelSize: 10
                        }
                    }

                    // =================== system ===================
                    Column {
                        visible: win.section === "system"
                        width: parent.width
                        spacing: 10

                        Text {
                            width: parent.width
                            text: "control center \u2014 the same controls as in the notifications panel footer"
                            color: M.muted
                            font.family: M.fontMono
                            font.pixelSize: 10
                        }
                        ControlCenter {
                            width: 280
                            maxHeight: 520
                            st: win.st
                        }
                    }

                    // =================== shell ===================
                    Column {
                        visible: win.section === "shell"
                        width: parent.width
                        spacing: 10

                        SectionLabel { text: "bar" }
                        RowToggle {
                            label: "clock seconds"
                            desc: "show HH:mm:ss instead of HH:mm"
                            checked: win.st ? win.st.clockSeconds : true
                            onToggled: win.st.setClockSeconds(!win.st.clockSeconds)
                        }
                        RowToggle {
                            label: "system counters"
                            desc: "ram, cpu, gpu temperature and vram in the bar"
                            checked: win.st ? win.st.showStats : true
                            onToggled: win.st.setShowStats(!win.st.showStats)
                        }

                        Hair { width: 440 }

                        SectionLabel { text: "notifications" }
                        RowSlider {
                            label: "toast time"
                            from: 1000
                            to: 10000
                            unit: "ms"
                            value: win.st ? win.st.toastMs : 2500
                            onMoved: function (v) { win.st.setToastMs(v) }
                        }

                        Hair { width: 440 }

                        SectionLabel { text: "control center quick tile" }
                        Flow {
                            width: parent.width
                            spacing: 6
                            Repeater {
                                model: win.quickGlyphs
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool cur: win.st && win.st.quickGlyph === modelData.g
                                    width: 40; height: 40
                                    radius: M.radiusXs
                                    color: cur ? M.surface2 : M.surface
                                    border.width: 1
                                    border.color: cur ? M.accent : M.border
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.g
                                        color: cur ? M.accent : M.text
                                        font.family: T.iconFamily
                                        font.pixelSize: 16
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.st.setQuickGlyph(modelData.g)
                                    }
                                }
                            }
                        }
                    }

                    // =================== theme ===================
                    Column {
                        visible: win.section === "theme"
                        width: parent.width
                        spacing: 10

                        SectionLabel { text: "matugen templates" }
                        Repeater {
                            model: win.st ? win.st.templateList : []
                            delegate: RowToggle {
                                required property var modelData
                                label: modelData.label
                                desc: "~/" + modelData.out
                                checked: win.st ? win.st.cfg[modelData.key] === true : false
                                onToggled: win.st.toggleTemplate(modelData.key)
                            }
                        }
                        ActionButton {
                            label: "apply theme"
                            onClicked: win.st.applyTheme()
                        }
                        Text {
                            width: parent.width
                            text: win.st ? win.st.themeStatus : ""
                            color: M.muted
                            font.family: M.fontMono
                            font.pixelSize: 10
                        }
                        Text {
                            width: parent.width
                            text: "source: " + (win.st ? win.st.source : "") + (win.st && win.st.source === "color" ? " " + win.st.color : " " + (win.st ? win.st.wallpaper.split("/").pop() : ""))
                            color: M.muted
                            font.family: M.fontMono
                            font.pixelSize: 10
                            elide: Text.ElideMiddle
                        }
                    }
                }
            }
        }
    }
}
