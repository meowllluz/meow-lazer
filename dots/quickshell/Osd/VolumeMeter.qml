import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../Theme/Meow.js" as M
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Volume meter in the Meow Linux look:
//   plate: ink circle with a hairline border; track ring hairline; value arc in meterColour
//   arc starts at the bottom and runs clockwise, 270 deg at 100%, "MAX" at >= 99.5%
//   value: Google Sans bold in the middle; label: mono lowercase to the right
//   hover/selected: scale 1.04 + soft glow halo in the meter colour (site .req-card:hover style);
//   master = pink accent glow, app meters = warm paper glow
//   wheel over the meter adjusts its volume, dragging vertically does the same
Item {
    id: root

    property var st: null
    property string nodeKey: "master"
    property var node: null
    property string label: ""
    property real circleSize: 100
    property color meterColour: MeowColors.accentFill
    property bool isMaster: false
    property bool selected: false

    readonly property real volume: node && node.audio ? Math.max(0, Math.min(1, node.audio.volume)) : 0
    readonly property bool muted: node && node.audio ? node.audio.muted : false
    readonly property real volumeDisplay: volAnim.value
    readonly property real rad: circleSize / 2

    width: circleSize + 12 + labelText.width
    height: circleSize

    onVolumeChanged: volAnim.run(volume, 400, E.outQuint)
    onSelectedChanged: {
        selScale.run(selected ? 1.04 : 1, 400, M.easeSpring)
        selGlow.run(selected ? 1 : 0, selected ? 200 : 300, M.easeStd)
    }

    OsuAnim { id: volAnim; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: selScale; curve: M.easeSpring; from: 1; to: 1 }
    OsuAnim { id: selGlow; curve: M.easeStd; from: 0; to: 0 }

    Component.onCompleted: {
        volAnim.jump(volume)
        selScale.jump(selected ? 1.04 : 1)
        selGlow.jump(selected ? 1 : 0)
    }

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
            dragDelta += d / 200
            if (Math.abs(dragDelta) >= 0.01 && root.node && root.node.audio) {
                root.node.audio.volume = Math.max(0, Math.min(1, root.node.audio.volume - dragDelta))
                dragDelta = 0
                if (root.st) root.st.osdPingN++
            }
        }
    }

    Item {
        id: circleWrap
        width: root.circleSize
        height: root.circleSize
        scale: selScale.value

        // glow halo (blurred disc of the meter colour) - only while hovered/selected
        Rectangle {
            anchors.centerIn: parent
            width: root.circleSize + 6
            height: width
            radius: width / 2
            color: root.meterColour
            opacity: 0.42 * selGlow.value
            visible: opacity > 0.002
            layer.enabled: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 1.0
                blurMax: 48
                autoPaddingEnabled: true
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: MeowColors.surface
            border.width: 1
            border.color: selGlow.value > 0.5 ? Qt.rgba(root.meterColour.r, root.meterColour.g, root.meterColour.b, 0.75) : MeowColors.border
        }

        Shape {
            anchors.fill: parent
            ShapePath {
                strokeColor: MeowColors.border
                strokeWidth: Math.max(3, root.rad * 0.035)
                fillColor: "transparent"
                PathAngleArc {
                    centerX: root.rad; centerY: root.rad
                    radiusX: root.rad * 0.76; radiusY: root.rad * 0.76
                    startAngle: 0; sweepAngle: 359.9
                }
            }
            ShapePath {
                strokeColor: root.meterColour
                strokeWidth: Math.max(3, root.rad * 0.035)
                fillColor: "transparent"
                PathAngleArc {
                    centerX: root.rad; centerY: root.rad
                    radiusX: root.rad * 0.76; radiusY: root.rad * 0.76
                    startAngle: 90
                    sweepAngle: root.volumeDisplay * 270
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: root.volumeDisplay >= 0.995 ? "MAX" : "" + Math.round(root.volumeDisplay * 100)
            color: MeowColors.text
            font.family: T.defaultFont
            font.pixelSize: Math.round(0.2 * root.circleSize)
            font.bold: true
        }
    }

    // MuteButton (master only): hairline circle under the number
    Item {
        visible: root.isMaster
        x: root.rad - 15
        y: root.rad + 0.3 * root.circleSize - 12
        width: 30; height: 30

        Rectangle {
            anchors.fill: parent
            radius: 15
            color: MeowColors.surface
            border.width: 1
            border.color: muteHover.hovered ? MeowColors.accent : MeowColors.border
            Behavior on border.color { ColorAnimation { duration: 200 } }
        }
        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: root.muted ? -1 : 0
            text: root.muted ? "\uf075f" : "\uf028"
            color: root.muted ? MeowColors.muted : MeowColors.text
            font.family: T.iconFamily
            font.pixelSize: root.muted ? 11 : 13
        }
        HoverHandler { id: muteHover; cursorShape: Qt.PointingHandCursor }
        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (root.node && root.node.audio) root.node.audio.muted = !root.node.audio.muted
                if (root.st) root.st.osdPingN++
            }
        }
    }

    Text {
        id: labelText
        x: root.circleSize + 12
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 150)
        text: root.label
        color: root.selected ? root.meterColour : MeowColors.muted
        elide: Text.ElideRight
        font.family: M.fontMono
        font.pixelSize: 12
        font.letterSpacing: 0.4
    }
}
