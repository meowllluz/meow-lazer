import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../Theme/Palette.js" as P
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// osu!lazer settings screen: sidebar (pink bar on the active item) + content pane.
// Sections: "общее" (font) and "цвета" (matugen templates toggles + apply).
PanelWindow {
    id: win
    property var st
    readonly property int section: st ? st.settingsSection : 0
    property var families: []

    visible: st.settingsOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "dots-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: win.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors { top: true; left: true; right: true; bottom: true }
    margins {
        top: Math.max(0, Math.round((screen.height - 600) / 2))
        bottom: Math.max(0, Math.round((screen.height - 600) / 2))
        left: Math.max(0, Math.round((screen.width - 860) / 2))
        right: Math.max(0, Math.round((screen.width - 860) / 2))
    }

    Process {
        id: fcProc
        command: ["sh", "-c", "fc-list : family | tr ',' '\\n' | sort -u"]
        stdout: StdioCollector {
            id: fcOut
            onStreamFinished: {
                var arr = []
                var lines = fcOut.text.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var f = lines[i].trim()
                    if (f !== "" && f.indexOf("Nerd Font") < 0 && f.indexOf("Noto ") < 0 && f.indexOf("DejaVu") < 0) arr.push(f)
                }
                win.families = arr
            }
        }
    }
    onVisibleChanged: if (visible && families.length === 0) fcProc.running = true

    function close() { st.settingsOpen = false }

    Rectangle {
        anchors.fill: parent
        radius: T.radiusCard
        color: P.surfaceContainer
        border.width: 1
        border.color: P.outlineVariant
        clip: true
        opacity: win.visible ? 1 : 0
        scale: win.visible ? 1 : 0.97
        Behavior on opacity { NumberAnimation { duration: 100; easing.type: Easing.OutQuint } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } }

        // ---- sidebar ------------------------------------------------------
        Rectangle {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: 210
            color: P.surfaceContainerLow
            radius: T.radiusCard

            Column {
                anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 16 }
                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "dots"
                    color: P.onSurface
                    font.family: win.st ? win.st.font : T.defaultFont
                    font.pixelSize: 22
                    font.bold: true
                }

                Item { width: 1; height: 8 }

                Repeater {
                    model: [
                        { title: "Общее", glyph: "\uf013" },
                        { title: "Цвета", glyph: "\uf1fc" }
                    ]
                    delegate: Item {
                        id: sideItem
                        required property var modelData
                        required property int index
                        width: 210
                        height: T.buttonHeight

                        Rectangle {
                            visible: win.section === sideItem.index
                            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                            width: 4
                            height: 22
                            radius: 2
                            color: P.osuPink
                        }
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4
                            radius: T.radius
                            color: win.section === sideItem.index ? P.a(P.onSurface, 0.06) : (sideMouse.containsMouse ? P.a(P.onSurface, 0.04) : "transparent")
                            Text {
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 20 }
                                text: sideItem.modelData.glyph
                                color: win.section === sideItem.index ? P.onSurface : P.onSurfaceVariant
                                font.family: T.iconFamily
                                font.pixelSize: 16
                            }
                            Text {
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 50 }
                                text: sideItem.modelData.title
                                color: win.section === sideItem.index ? P.onSurface : P.onSurfaceVariant
                                font.family: win.st ? win.st.font : T.defaultFont
                                font.pixelSize: 16
                                font.bold: win.section === sideItem.index
                            }
                        }
                        MouseArea {
                            id: sideMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.st.settingsSection = sideItem.index
                        }
                    }
                }
            }
        }

        // ---- content pane -------------------------------------------------
        Item {
            anchors { left: parent.left; leftMargin: 210; right: parent.right; top: parent.top; bottom: parent.bottom }

            Text {
                id: heading
                anchors { left: parent.left; top: parent.top; leftMargin: 28; topMargin: 22 }
                text: "настройки"
                color: P.onSurface
                font.family: win.st ? win.st.font : T.defaultFont
                font.pixelSize: T.fontSizeTitle
                font.bold: true
            }
            Text {
                anchors { left: heading.left; top: heading.bottom; leftMargin: 2 }
                text: "измените поведение dots"
                color: P.onSurfaceVariant
                font.family: win.st ? win.st.font : T.defaultFont
                font.pixelSize: 15
            }

            // ================= ОБЩЕЕ =================
            Flickable {
                visible: win.section === 0
                anchors { left: parent.left; right: parent.right; top: heading.bottom; bottom: parent.bottom }
                anchors.topMargin: 40
                anchors.leftMargin: 28
                anchors.rightMargin: 28
                anchors.bottomMargin: 20
                contentHeight: generalCol.implicitHeight
                clip: true

                Column {
                    id: generalCol
                    width: parent.width
                    spacing: 10

                    Text {
                        text: "Шрифт интерфейса"
                        color: P.onSurface
                        font.family: win.st ? win.st.font : T.defaultFont
                        font.pixelSize: T.fontSizeHeading2
                        font.bold: true
                    }
                    Text {
                        text: "сейчас: " + (win.st ? win.st.font : "")
                        color: P.onSurfaceVariant
                        font.family: win.st ? win.st.font : T.defaultFont
                        font.pixelSize: 14
                    }

                    Rectangle {
                        width: parent.width
                        height: 320
                        radius: T.radiusField
                        color: P.surfaceContainerHigh
                        clip: true

                        ListView {
                            anchors.fill: parent
                            anchors.margins: 4
                            model: win.families
                            clip: true
                            spacing: 2
                            boundsBehavior: Flickable.StopAtBounds
                            delegate: Item {
                                id: fontRow
                                required property string modelData
                                width: ListView.view.width
                                height: 36
                                readonly property bool current: modelData === win.st.font
                                Rectangle {
                                    anchors.fill: parent
                                    radius: T.radius
                                    color: fontRow.current ? P.a(P.primary, 0.15)
                                        : (fontMouse.containsMouse ? P.a(P.onSurface, 0.06) : "transparent")
                                }
                                Text {
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: fontRow.modelData
                                    color: fontRow.current ? P.osuYellow : P.onSurface
                                    font.family: fontRow.modelData
                                    font.pixelSize: 15
                                    font.bold: fontRow.current
                                }
                                MouseArea {
                                    id: fontMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.st.setFont(fontRow.modelData)
                                }
                            }
                        }
                    }
                }
            }

            // ================= ЦВЕТА =================
            Flickable {
                visible: win.section === 1
                anchors { left: parent.left; right: parent.right; top: heading.bottom; bottom: parent.bottom }
                anchors.topMargin: 40
                anchors.leftMargin: 28
                anchors.rightMargin: 28
                anchors.bottomMargin: 20
                contentHeight: colorsCol.implicitHeight
                clip: true

                Column {
                    id: colorsCol
                    width: parent.width
                    spacing: 10

                    Text {
                        text: "Что красить"
                        color: P.onSurface
                        font.family: win.st ? win.st.font : T.defaultFont
                        font.pixelSize: T.fontSizeHeading2
                        font.bold: true
                    }
                    Text {
                        text: "шаблоны matugen, которые перезаписываются при смене обоев"
                        color: P.onSurfaceVariant
                        font.family: win.st ? win.st.font : T.defaultFont
                        font.pixelSize: 14
                    }

                    Rectangle {
                        width: parent.width
                        height: tplCol.implicitHeight + 16
                        radius: T.radiusField
                        color: P.surfaceContainerHigh

                        Column {
                            id: tplCol
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 14 }
                            spacing: 0

                            Repeater {
                                model: win.st.templateList
                                delegate: Item {
                                    id: tplRow
                                    required property var modelData
                                    width: parent.width
                                    height: T.buttonHeight
                                    Text {
                                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                        text: tplRow.modelData.label
                                        color: P.onSurface
                                        font.family: win.st ? win.st.font : T.defaultFont
                                        font.pixelSize: 16
                                    }
                                    Text {
                                        anchors { right: toggle.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                        text: tplRow.modelData.out
                                        color: P.onSurfaceVariant
                                        font.family: win.st ? win.st.font : T.defaultFont
                                        font.pixelSize: 11
                                        elide: Text.ElideLeft
                                        width: Math.min(implicitWidth, 260)
                                        horizontalAlignment: Text.AlignRight
                                    }
                                    OsuToggle {
                                        id: toggle
                                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                        checked: win.st.cfg ? win.st.cfg[tplRow.modelData.key] : false
                                        onToggled: win.st.toggleTemplate(tplRow.modelData.key)
                                    }
                                }
                            }
                        }
                    }

                    Item { width: 1; height: 6 }

                    Row {
                        spacing: 10
                        OsuButton {
                            st: win.st
                            text: "применить цвета"
                            onClicked: win.st.applyTheme()
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: win.st.themeStatus
                            color: win.st.themeError !== "" ? P.error : P.onSurfaceVariant
                            font.family: win.st ? win.st.font : T.defaultFont
                            font.pixelSize: 13
                        }
                    }

                    Item { width: 1; height: 4 }

                    // обои: путь
                    Text {
                        text: "Обои"
                        color: P.onSurface
                        font.family: win.st ? win.st.font : T.defaultFont
                        font.pixelSize: T.fontSizeHeading2
                        font.bold: true
                    }
                    Rectangle {
                        width: parent.width
                        height: T.buttonHeight
                        radius: T.radiusField
                        color: P.surfaceContainerHigh
                        TextInput {
                            id: wallField
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 12 }
                            text: win.st ? win.st.wallpaper : ""
                            color: P.onSurface
                            font.family: win.st ? win.st.font : T.defaultFont
                            font.pixelSize: 14
                            clip: true
                            onEditingFinished: win.st.setWallpaper(text)
                        }
                    }
                    Text {
                        text: "тёмная тема"
                        color: P.onSurfaceVariant
                        font.family: win.st ? win.st.font : T.defaultFont
                        font.pixelSize: 14
                    }
                    OsuToggle {
                        checked: win.st ? win.st.mode === "dark" : true
                        onToggled: win.st.setMode(win.st.mode === "dark" ? "light" : "dark")
                    }
                    Item { width: 1; height: 20 }
                }
            }
        }

        // close on click outside? no — close button in corner
        Text {
            anchors { right: parent.right; top: parent.top; margins: 14 }
            text: "\uf00d"
            color: P.onSurfaceVariant
            font.family: T.iconFamily
            font.pixelSize: 16
            MouseArea {
                anchors.fill: parent
                anchors.margins: -8
                cursorShape: Qt.PointingHandCursor
                onClicked: win.close()
            }
        }
    }
}
