import QtQuick
import Quickshell
import Quickshell.Io
import "../Theme/Meow.js" as M
import "../Theme"

// Simple in-panel file picker: browses directories with `ls`, picks an image file or a folder.
// mode: "file" (pick an image) or "dir" (pick a folder: shows a "use this folder" action).
Item {
    id: root
    property string mode: "file"
    property string startDir: ""
    property string title: "pick a file"
    property var filters: ["png", "jpg", "jpeg", "webp", "gif", "bmp"]
    signal picked(string path)
    signal cancelled()

    visible: false
    anchors.fill: parent

    property string dir: ""
    property var entries: []      // [{ name, isDir }]
    property bool loading: false
    property string error: ""

    readonly property string homeDir: Quickshell.env("HOME")

    function openAt(path) {
        root.dir = path !== "" ? path : root.homeDir
        root.visible = true
        root.scan()
        appear.run(1, 220, M.easeEmph)
    }
    function close() {
        appear.run(0, 180, M.easeStd)
        hideTimer.restart()
    }
    function scan() {
        root.loading = true
        root.error = ""
        lsProc.command = ["sh", "-c", "ls -1Ap -- \"$PICK_DIR\" 2>&1"]
        lsProc.environment = { "PICK_DIR": root.dir }
        lsProc.running = true
    }
    function goUp() {
        var d = root.dir
        if (d.lastIndexOf("/") <= 0) d = "/"
        else d = d.slice(0, d.lastIndexOf("/"))
        root.dir = d === "" ? "/" : d
        root.scan()
    }
    function enter(name) {
        var p = (root.dir === "/" ? "" : root.dir) + "/" + name
        if (root.dir.endsWith("/")) p = root.dir + name
        root.dir = p
        root.scan()
    }
    function isImage(name) {
        var i = name.lastIndexOf(".")
        if (i < 0) return false
        var ext = name.slice(i + 1).toLowerCase()
        return root.filters.indexOf(ext) >= 0
    }

    OsuAnim { id: appear; curve: M.easeEmph; from: 0; to: 0 }
    Timer { id: hideTimer; interval: 200; onTriggered: if (appear.value < 0.05) root.visible = false }

    Process {
        id: lsProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false
                var txt = text
                if (txt.indexOf("ls:") >= 0 && txt.indexOf(":") < 4) { root.error = txt.trim(); root.entries = []; return }
                var out = []
                var ls = txt.split("\n")
                for (var i = 0; i < ls.length; i++) {
                    var l = ls[i]
                    if (l === "" || l === "." || l === "..") continue
                    var isDir = l.charAt(l.length - 1) === "/"
                    var name = isDir ? l.slice(0, -1) : l
                    if (name.charAt(0) === ".") continue
                    if (!isDir && (root.mode === "dir" || !root.isImage(name))) continue
                    out.push({ name: name, isDir: isDir })
                }
                out.sort(function (a, b) {
                    if (a.isDir !== b.isDir) return a.isDir ? -1 : 1
                    return a.name.localeCompare(b.name)
                })
                root.entries = out
            }
        }
    }

    // dim behind the dialog: swallow clicks
    Rectangle {
        anchors.fill: parent
        color: "#66000000"
        opacity: appear.value
        MouseArea {
            anchors.fill: parent
            onClicked: { root.close(); root.cancelled() }
        }
    }

    Rectangle {
        id: dialog
        width: Math.min(420, root.width - 40)
        height: Math.min(480, root.height - 60)
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)
        radius: M.radiusM
        color: MeowColors.bg
        border.width: 1
        border.color: MeowColors.border
        opacity: appear.value
        scale: 0.94 + 0.06 * appear.value
        clip: true

        MouseArea { anchors.fill: parent }   // block clicks to the dim behind

        Text {
            id: headText
            x: 16
            y: 14
            text: root.title
            color: MeowColors.text
            font.family: M.fontSans
            font.pixelSize: 16
            font.bold: true
        }
        Text {
            x: 16
            y: 38
            width: parent.width - 32
            text: root.dir
            color: MeowColors.muted
            elide: Text.ElideMiddle
            font.family: M.fontMono
            font.pixelSize: 10
        }
        Rectangle {
            id: headLine
            x: 0
            y: 58
            width: parent.width
            height: 1
            color: MeowColors.border
        }

        // action row: up + (dir mode) use this folder
        Row {
            id: actions
            x: 12
            y: headLine.y + 8
            spacing: 8
            height: 28

            Rectangle {
                width: 64
                height: 28
                radius: M.radiusXs
                color: upMa.containsMouse ? MeowColors.surface2 : MeowColors.surface
                border.width: 1
                border.color: upMa.containsMouse ? MeowColors.accent : MeowColors.border
                Text {
                    anchors.centerIn: parent
                    text: ".."
                    color: MeowColors.text
                    font.family: M.fontMono
                    font.pixelSize: 12
                }
                MouseArea {
                    id: upMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goUp()
                }
            }
            Rectangle {
                visible: root.mode === "dir"
                width: useText.implicitWidth + 24
                height: 28
                radius: M.radiusXs
                color: useMa.containsMouse ? M.a(MeowColors.accentFill, 0.25) : M.a(MeowColors.accentFill, 0.12)
                border.width: 1
                border.color: MeowColors.accent
                Text {
                    id: useText
                    anchors.centerIn: parent
                    text: "use this folder"
                    color: MeowColors.accent
                    font.family: M.fontMono
                    font.pixelSize: 11
                }
                MouseArea {
                    id: useMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.picked(root.dir); root.close() }
                }
            }
        }

        ListView {
            id: list
            anchors {
                left: parent.left
                right: parent.right
                top: actions.bottom
                bottom: parent.bottom
                leftMargin: 12
                rightMargin: 12
                topMargin: 8
                bottomMargin: 12
            }
            clip: true
            model: root.entries
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: row
                required property var modelData
                width: list.width
                height: 34
                radius: M.radiusXs
                color: rowMa.containsMouse ? MeowColors.surface2 : MeowColors.surface
                border.width: 1
                border.color: rowMa.containsMouse ? MeowColors.accent : MeowColors.border
                Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.isDir ? "\uf07b" : "\uf03e"
                    color: row.modelData.isDir ? MeowColors.accent : MeowColors.muted
                    font.family: "Symbols Nerd Font"
                    font.pixelSize: 13
                }
                Text {
                    x: 34
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 44
                    text: row.modelData.name
                    color: MeowColors.text
                    elide: Text.ElideMiddle
                    font.family: M.fontMono
                    font.pixelSize: 12
                }
                MouseArea {
                    id: rowMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (row.modelData.isDir) root.enter(row.modelData.name)
                        else { root.picked(root.dir + (root.dir.endsWith("/") ? "" : "/") + row.modelData.name); root.close() }
                    }
                }
            }
        }

        Text {
            visible: root.loading || root.error !== ""
            anchors.centerIn: list
            text: root.loading ? "reading..." : root.error
            color: MeowColors.muted
            font.family: M.fontMono
            font.pixelSize: 11
        }
        Text {
            visible: !root.loading && root.error === "" && root.entries.length === 0
            anchors.centerIn: list
            text: root.mode === "dir" ? "no folders here" : "no images here"
            color: MeowColors.muted
            font.family: M.fontMono
            font.pixelSize: 11
        }
    }
}
