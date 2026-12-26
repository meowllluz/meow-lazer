import QtQuick
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// osu.Game/Overlays/Notifications/Notification.cs + SimpleNotification.cs + NotificationLight
//   NotificationLight: 6x15 rounded bar, LEFT of MainContent (Margin.Right 5), colours.Green
//     with Glow (Opacity 0.18, Radius 14); visible only while unread (FadeTo 0/1, 100 ms)
//   MainContent: CornerRadius 6, Background3 (#3d3946) -> hover Background2 (#494554) 200 OutQuint
//   grid min height 60:
//     IconContent 40 wide: iconBackground fills it with Background5 (#24222a); white icon 16 (info circle)
//     content: Padding 10, text 14 Medium; text has Padding.Right 10
//     CloseButton 28 wide: background box Gray(0).Opacity(0.15) = black 15%, FadeIn/FadeOut 200 OutQuint;
//       icon 12 check, Colour Foreground1 (#948fa3) -> hover Content1 (white) 200 OutQuint
//   Load: FadeInFromZero(200), MainContent.MoveToX(width -> 0, 500, OutQuint),
//         FlashColour(White.Opacity(0.8), 2000, OutQuart) (additive white flash)
//   Close: FadeOut(100)  (fling left dismisses through FadeOut 600 In)
Item {
    id: root
    property var st: null
    property var entry: null
    property bool animateIn: entry ? entry.fresh === true : false
    // DragContainer.OnDragStart: dragging is only for notifications in the toast tray
    property bool draggable: false
    property real dragOffset: 0
    property bool springing: false
    readonly property real dragX: springing ? back.value : dragOffset
    property bool suppressClick: false

    readonly property bool read: entry ? entry.read : false

    width: parent ? parent.width : 280
    height: Math.max(60, body.implicitHeight + 20)
    // MainContent.AutoSizeDuration 400, OutQuint
    Behavior on height { NumberAnimation { duration: 400; easing.type: Easing.OutQuint } }
    // DragContainer: rubber band offset + Rotation = Math.Min(0, X * 0.1f)
    transform: Translate { x: root.dragX }
    rotation: Math.min(0, root.dragX * 0.1)
    OsuAnim { id: back; curve: E.outElastic; from: 0; to: 0 }

    signal closed()

    OsuAnim { id: fadeIn; curve: E.linear; from: 0; to: 1 }
    OsuAnim { id: slideIn; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: flash; curve: E.outQuart; from: 0; to: 0 }
    OsuAnim { id: lightIn; curve: E.linear; from: 0; to: 1 }
    OsuAnim { id: hoverBg; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: closeBg; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: closeIcon; curve: E.outQuint; from: 0; to: 0 }

    opacity: fadeIn.value

    Component.onCompleted: {
        fadeIn.jump(1)
        lightIn.jump(read ? 0 : 1)
        if (animateIn) {
            if (entry) entry.fresh = false
            fadeIn.jump(0)
            slideIn.jump(root.width)
            flash.jump(0.8)
            fadeIn.run(1, 200, E.linear)
            slideIn.run(0, 500, E.outQuint)
            flash.run(0, 2000, E.outQuart)
        }
    }

    // Light
    Rectangle {
        id: light
        x: 0
        y: (root.height - 15) / 2
        width: 6
        height: 15
        radius: 3
        color: "#88b300"
        opacity: lightIn.value
    }

    Item {
        id: mainContent
        x: 11 + slideIn.value
        width: root.width - 11
        height: root.height

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: "#3d3946"
        }
        Rectangle {
            anchors.fill: parent
            radius: 6
            color: "#494554"
            opacity: hoverBg.value
        }
        Rectangle {
            anchors.fill: parent
            radius: 6
            color: "#ffffff"
            opacity: flash.value        // FlashColour(White.Opacity(0.8), 2000, OutQuart)
        }

        // IconContent (40 wide)
        Item {
            x: 0; y: 0
            width: 40
            height: parent.height
            Rectangle {
                anchors.fill: parent
                color: "#24222a"        // Background5
            }
            Text {
                anchors.centerIn: parent
                text: "\uf05a"          // FontAwesome.Solid.InfoCircle
                color: "#ffffff"
                font.family: T.iconFamily
                font.pixelSize: 16
            }
        }

        // text (Padding 10; OsuTextFlow size 14 Medium, Padding.Right 10)
        Text {
            id: body
            x: 50
            y: 10
            width: parent.width - 40 - 28 - 20
            text: root.entry ? (root.entry.summary + (root.entry.body ? "\n" + root.entry.body : "")) : ""
            color: "#ffffff"
            wrapMode: Text.Wrap
            font.family: root.st ? root.st.font : T.defaultFont
            font.pixelSize: 14
            font.weight: Font.Medium
            lineHeight: 1.15
        }

        // CloseButton (28 wide, full height)
        Item {
            id: closeBtn
            x: parent.width - 28
            y: 0
            width: 28
            height: parent.height

            Rectangle {
                anchors.fill: parent
                color: "#26000000"      // Gray(0).Opacity(0.15)
                opacity: closeBg.value
            }
            Text {
                anchors.centerIn: parent
                text: "\uf00c"          // FontAwesome.Solid.Check
                color: closeIcon.value > 0.5 ? "#ffffff" : "#948fa3"   // Content1 -> Foreground1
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

        MouseArea {
            id: cardMouse
            anchors.fill: parent
            hoverEnabled: true
            property real downPX: 0

            onPressed: function (mouse) {
                root.suppressClick = false
                if (!root.draggable) return
                var p = root.mapToItem(root.parent, mouse.x, mouse.y)
                downPX = p.x - root.dragX
            }
            onPositionChanged: function (mouse) {
                if (!root.draggable || !pressed) return
                var p = root.mapToItem(root.parent, mouse.x, mouse.y)
                var change = p.x - downPX
                // Diminish the drag distance to simulate a "rubber band" feeling
                var len = Math.abs(change)
                if (len > 0) change = Math.sign(change) * Math.pow(len, 0.8)
                if (Math.abs(change) > 1) root.suppressClick = true
                root.springing = false
                root.dragOffset = change
            }
            onReleased: function (mouse) {
                if (!root.draggable) return
                if (root.dragX > 30) {
                    // dragged far enough to the right -> forward into the overlay list
                    if (root.st && root.entry) root.st.forwardToast(root.entry)
                } else if (root.dragX < -100) {
                    // fling left -> dismiss
                    root.triggerClose()
                } else if (root.dragX !== 0) {
                    // ResetPosition: MoveTo(0, 800, OutElastic)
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
    }

    HoverHandler {
        id: hover
        onHoveredChanged: {
            hoverBg.run(hover.hovered ? 1 : 0, 200, E.outQuint)
        }
    }

    Connections {
        target: closeMouse
        function onContainsMouseChanged() {
            closeBg.run(closeMouse.containsMouse ? 1 : 0, 200, E.outQuint)
            closeIcon.run(closeMouse.containsMouse ? 1 : 0, 200, E.outQuint)
        }
    }

    Connections {
        target: root.entry && root.entry.n !== undefined ? root.entry.n : null
        function onClosed() {
            if (root.entry && root.st) root.st.dropNote(root.entry)
        }
    }

    function triggerClose() {
        if (root.st && root.entry) root.st.dismissNote(root.entry)
    }
}
