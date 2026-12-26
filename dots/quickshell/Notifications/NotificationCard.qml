import QtQuick
import QtQuick.Effects
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Notification card in the Meow Linux look (DESIGN.md): flat ink plate, hairline border, pink accent
//   plate: surface + 1px border, radius 12; hover: border accent + soft pink glow (like .req-card:hover)
//   unread marker: 4x16 accent pill on the left (fades out once read)
//   icon tile: 40x40 surface-2, radius 12, mono icon
//   text: Google Sans 15, summary + body
//   close (check) button: 28 wide, hover -> accent icon
//   Load: fade 200 + slide from the right 500 OutQuint + white flash
Item {
    id: root
    property var st: null
    property var entry: null
    // DragContainer.OnDragStart: dragging is only for notifications in the toast tray
    property bool draggable: false
    property real dragOffset: 0
    property bool springing: false
    readonly property real dragX: springing ? back.value : dragOffset
    property bool suppressClick: false

    readonly property bool read: entry ? entry.read : false

    width: parent ? parent.width : 280
    height: Math.max(56, body.implicitHeight + 20)
    Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    transform: Translate { x: root.dragX - closeOut.value * 14 }
    rotation: Math.min(0, root.dragX * 0.1)
    OsuAnim { id: back; curve: E.outElastic; from: 0; to: 0 }

    OsuAnim { id: fadeIn; curve: E.linear; from: 0; to: 1 }
    OsuAnim { id: slideIn; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: flash; curve: E.outQuart; from: 0; to: 0 }
    OsuAnim { id: lightIn; curve: E.linear; from: 0; to: 1 }
    OsuAnim { id: hoverBg; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: closeOut; curve: E.outQuad; from: 0; to: 0 }
    Timer {
        id: closeTimer
        interval: 170
        onTriggered: if (root.st && root.entry) root.st.dismissNote(root.entry)
    }
    OsuAnim { id: closeBg; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: closeIcon; curve: E.outQuint; from: 0; to: 0 }

    opacity: fadeIn.value * (1 - closeOut.value)

    Component.onCompleted: {
        fadeIn.jump(1)
        lightIn.jump(read ? 0 : 1)
        if (root.st && root.entry && root.st.isFresh(root.entry)) {
            fadeIn.jump(0)
            slideIn.jump(24)
            flash.jump(0.35)
            fadeIn.run(1, 200, E.linear)
            slideIn.run(0, 400, E.outQuint)
            flash.run(0, 1200, E.outQuart)
        }
    }
    onReadChanged: lightIn.run(read ? 0 : 1, 150, E.linear)

    // soft glow behind the plate on hover (site .req-card:hover box-shadow)
    Rectangle {
        anchors.fill: plate
        radius: plate.radius
        color: MeowColors.accentFill
        opacity: 0.32 * hoverBg.value
        visible: opacity > 0.002
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1.0
            blurMax: 40
            autoPaddingEnabled: true
        }
    }

    // unread marker
    Rectangle {
        x: 0
        y: (root.height - 16) / 2
        width: 4
        height: 16
        radius: 2
        color: MeowColors.accent
        opacity: lightIn.value
    }

    Rectangle {
        id: plate
        x: 12
        width: root.width - 12
        height: root.height
        radius: Math.min(M.radiusS, height / 2)
        color: hoverBg.value > 0.5 ? MeowColors.surface2 : MeowColors.surface
        border.width: 1
        border.color: Qt.rgba(MeowColors.accent.r, MeowColors.accent.g, MeowColors.accent.b, 0.25 + 0.6 * hoverBg.value)
        clip: true

        // load flash
        Rectangle {
            anchors.fill: parent
            color: MeowColors.text
            opacity: flash.value
        }

        // icon tile
        Rectangle {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            height: 36
            radius: M.radiusXs + 2
            color: MeowColors.surface2
            Text {
                anchors.centerIn: parent
                text: "\uf05a"                        // info circle
                color: hoverBg.value > 0.5 ? MeowColors.accent : MeowColors.muted
                font.family: T.iconFamily
                font.pixelSize: 15
            }
        }

        Text {
            id: body
            x: 58
            y: 11
            width: parent.width - 58 - 34
            text: root.entry ? (root.entry.summary + (root.entry.body ? "\n" + root.entry.body : "")) : ""
            color: MeowColors.text
            wrapMode: Text.Wrap
            font.family: M.fontSans
            font.pixelSize: 15
            lineHeight: 1.2
            elide: Text.ElideRight
            maximumLineCount: 4
        }

        MouseArea {
            id: cardMouse
            anchors.fill: parent
            hoverEnabled: true
            property real downPX: 0

            onPressed: function (mouse) {
                root.suppressClick = false
                if (!root.draggable || !root.st) return
                var p = root.mapToItem(root.parent, mouse.x, mouse.y)
                downPX = p.x - root.dragX
            }
            onPositionChanged: function (mouse) {
                if (!root.draggable || !pressed) return
                var p = root.mapToItem(root.parent, mouse.x, mouse.y)
                var change = p.x - downPX
                var len = Math.abs(change)
                if (len > 0) change = Math.sign(change) * Math.pow(len, 0.8)
                if (Math.abs(change) > 1) root.suppressClick = true
                root.springing = false
                root.dragOffset = change
            }
            onReleased: function (mouse) {
                if (!root.draggable || !root.st) return
                if (root.dragX > 30) {
                    // dragged right -> forward into the list
                    root.st.forwardToast(root.entry)
                } else if (root.dragX < -40) {
                    root.triggerClose()
                } else if (root.dragX !== 0) {
                    root.springing = true
                    back.jump(root.dragX)
                    back.run(0, 800, E.outElastic)
                }
            }
            onClicked: {
                if (root.suppressClick) { root.suppressClick = false; return }
                root.triggerClose()
            }
        }

        // close button sits above the card click area
        Item {
            id: closeBtn
            x: parent.width - 32
            y: 0
            width: 32
            height: parent.height

            Rectangle {
                anchors.centerIn: parent
                width: 24
                height: 24
                radius: 12
                color: MeowColors.surface2
                opacity: closeBg.value
            }
            Text {
                anchors.centerIn: parent
                text: "\uf00c"
                color: closeIcon.value > 0.5 ? MeowColors.accent : MeowColors.muted
                font.family: T.iconFamily
                font.pixelSize: 12
            }
            MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.triggerClose()
            }
        }
    }

    HoverHandler {
        id: hover
        onHoveredChanged: hoverBg.run(hover.hovered ? 1 : 0, hover.hovered ? 180 : 300, E.outQuint)
    }

    Connections {
        target: closeMouse
        function onContainsMouseChanged() {
            closeBg.run(closeMouse.containsMouse ? 1 : 0, 180, E.outQuint)
            closeIcon.run(closeMouse.containsMouse ? 1 : 0, 180, E.outQuint)
        }
    }

    Connections {
        target: root.entry && root.entry.n !== undefined ? root.entry.n : null
        function onClosed() {
            if (root.entry && root.st) root.st.dropNote(root.entry)
        }
    }

    property bool closing: false
    function triggerClose() {
        if (root.closing) return
        root.closing = true
        closeOut.run(1, 170, E.outQuad)
        closeTimer.restart()
    }
}
