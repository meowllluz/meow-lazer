import QtQuick
import "../Theme/OsColors.js" as Os
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// osu.Game/Overlays/Volume/VolumeMeter.cs (+ MasterVolumeMeter.cs, MuteButton.cs)
//   circle: Circle(CircleSize), background colours.Gray1 (#111111)
//   ring: band 0.75..0.78 of the diameter (CircularProgress masked at 0.78 over a 0.75 cover circle),
//     white, Progress = volume * 0.75, rotated 180 (starts at the bottom, clockwise); glow in meterColour
//   value: OsuFont.Numeric size 0.16 * CircleSize, centred; "MAX" at >= 0.995 (with meterColour glow)
//   DisplayVolume animates 400 OutQuint
//   selected: ScaleTo(1.04, 500, OutExpo) + selectedGlowContainer (Glow meterColour.Opacity(0.1), Radius 10) 500 OutExpo
//   label: 120x20 auto width, CornerRadius 10, Gray1, Margin.Left = CircleSize + 10, bold uppercase, padding 32
//   MasterVolumeMeter adds MuteButton: 30x30, radius 15, bg Gray1, border 3 (Gray1 -> PinkLight on hover,
//     500 OutQuint), icon 16 (muted: 12 + Margin.Right 2), at X = CircleSize/2, Y = CircleSize * 0.23
Item {
    id: root

    property var st: null
    property string nodeKey: "master"
    property var node: null          // PwNodeIface: audio.volume / audio.muted
    property string label: ""
    property real circleSize: 100
    property color meterColour: Os.blueDarker
    property bool isMaster: false
    property bool selected: false

    readonly property real volume: node && node.audio ? Math.max(0, Math.min(1, node.audio.volume)) : 0
    readonly property bool muted: node && node.audio ? node.audio.muted : false
    readonly property real volumeDisplay: volAnim.value
    property real paintSel: selGlow.value
    onPaintSelChanged: cv.requestPaint()
    onVolumeDisplayChanged: cv.requestPaint()

    width: circleSize + 10 + labelPill.width
    height: circleSize
    implicitWidth: width
    implicitHeight: height

    onVolumeChanged: volAnim.run(volume, 400, E.outQuint)
    onSelectedChanged: {
        selScale.run(selected ? 1.04 : 1, 500, E.outExpo)
        selGlow.run(selected ? 1 : 0, 500, E.outExpo)
    }

    OsuAnim { id: volAnim; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: selScale; curve: E.outExpo; from: 1; to: 1 }
    OsuAnim { id: selGlow; curve: E.outExpo; from: 0; to: 0 }

    Component.onCompleted: {
        volAnim.jump(volume)
        selScale.jump(selected ? 1.04 : 1)
        selGlow.jump(selected ? 1 : 0)
        cv.requestPaint()
    }

    function rgba(c, a) {
        var s = String(c)
        var r = parseInt(s.slice(1, 3), 16), g = parseInt(s.slice(3, 5), 16), b = parseInt(s.slice(5, 7), 16)
        return "rgba(" + r + "," + g + "," + b + "," + a + ")"
    }

    // wheel / drag over the meter selects it and adjusts its volume (Adjust + OnMouseDown drag)
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        onEntered: if (root.st) root.st.osdSelected = root.nodeKey
        onWheel: function (wheel) {
            if (wheel.angleDelta.y === 0) return
            if (root.st) root.st.osdSelected = root.nodeKey
            if (root.st) root.st.adjustNodeVolume(root.node, wheel.angleDelta.y / 120)
            if (root.st) root.st.osdPingN++
            wheel.accepted = true
        }
        property real lastY: 0
        property real dragDelta: 0
        onPressed: function (mouse) { lastY = mouse.y; dragDelta = 0 }
        onPositionChanged: function (mouse) {
            if (!pressed) return
            var d = mouse.y - lastY
            lastY = mouse.y
            dragDelta += d / 200                    // DragDelta += e.Delta.Y / 200
            if (Math.abs(dragDelta) >= 0.01 && root.node && root.node.audio) {
                root.node.audio.volume = Math.max(0, Math.min(1, root.node.audio.volume - dragDelta))
                dragDelta = 0
                if (root.st) root.st.osdPingN++
            }
        }
    }

    Item {
        id: circleWrap
        x: 0; y: 0
        width: root.circleSize; height: root.circleSize
        scale: selScale.value

        Canvas {
            id: cv
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var D = width, R = D / 2
                if (root.paintSel > 0.001) {
                    ctx.save()
                    ctx.shadowColor = root.rgba(root.meterColour, 0.55 * root.paintSel)
                    ctx.shadowBlur = 18
                    ctx.fillStyle = "#111111"
                    ctx.beginPath(); ctx.arc(R, R, R - 0.5, 0, Math.PI * 2); ctx.fill()
                    ctx.restore()
                }
                ctx.fillStyle = "#111111"           // colours.Gray1
                ctx.beginPath(); ctx.arc(R, R, R, 0, Math.PI * 2); ctx.fill()

                var ringR = 0.765 * R
                var lw = 0.03 * R
                var a0 = Math.PI / 2                 // Rotation 180: the arc starts at the bottom
                var a1 = a0 + root.volumeDisplay * 0.75 * Math.PI * 2
                ctx.lineWidth = lw
                ctx.lineCap = "butt"
                ctx.save()
                ctx.strokeStyle = root.rgba(root.meterColour, 0.9)
                ctx.shadowColor = String(root.meterColour)
                ctx.shadowBlur = 6
                ctx.beginPath(); ctx.arc(R, R, ringR, a0, a1, false); ctx.stroke()
                ctx.restore()
                ctx.strokeStyle = "#ffffff"
                ctx.beginPath(); ctx.arc(R, R, ringR, a0, a1, false); ctx.stroke()
            }
        }

        Text {
            anchors.centerIn: parent
            text: root.volumeDisplay >= 0.995 ? "MAX" : "" + Math.round(root.volumeDisplay * 100)
            color: "#ffffff"
            font.family: root.st ? root.st.font : T.defaultFont
            font.pixelSize: Math.round(0.16 * root.circleSize)
            font.weight: Font.Medium
        }
    }

    // MasterVolumeMeter: MuteButton at X = CircleSize / 2, Y = CircleSize * 0.23
    Item {
        visible: root.isMaster
        x: root.circleSize / 2 - 15
        y: root.circleSize / 2 + 0.23 * root.circleSize - 15
        width: 30; height: 30

        Rectangle {
            anchors.fill: parent
            radius: 15
            color: "#111111"
            border.width: 3
            border.color: muteHover.hovered ? Os.pinkLight : "#111111"
            Behavior on border.color { ColorAnimation { duration: 500; easing.type: Easing.OutQuint } }
        }
        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: root.muted ? -1 : 0   // muted: Margin.Right = 2
            text: root.muted ? "\uf075f" : "\uf028"
            color: "#ffffff"
            font.family: T.iconFamily
            font.pixelSize: root.muted ? 12 : 16
        }
        HoverHandler { id: muteHover }
        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (root.node && root.node.audio) root.node.audio.muted = !root.node.audio.muted
                if (root.st) root.st.osdPingN++
            }
        }
    }

    Rectangle {
        id: labelPill
        x: root.circleSize + 10
        y: (root.circleSize - 20) / 2
        width: labelText.implicitWidth + 64
        height: 20
        radius: 10
        color: "#111111"
        Text {
            id: labelText
            anchors.centerIn: parent
            text: root.label
            color: "#ffffff"
            font.family: root.st ? root.st.font : T.defaultFont
            font.pixelSize: 16
            font.bold: true
        }
    }
}
