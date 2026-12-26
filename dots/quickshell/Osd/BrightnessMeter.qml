import QtQuick
import QtQuick.Shapes
import "../Theme/Meow.js" as M
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Brightness OSD meter: same ring language as the volume meters (hairline track, accent arc
// from the bottom clockwise, value in the middle) with a sun glyph; wheel or drag adjusts.
Item {
    id: root
    property var st: null
    property real circleSize: 140
    readonly property real value: st ? Math.max(0, Math.min(1, st.brightness / 100)) : 0
    readonly property real rad: circleSize / 2

    width: circleSize + 12 + labelText.width
    height: circleSize

    OsuAnim { id: volAnim; curve: E.outQuint; from: 0; to: 0 }
    readonly property real shown: volAnim.value
    onValueChanged: volAnim.run(value, 300, E.outQuint)
    Component.onCompleted: volAnim.jump(value)

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onWheel: function (wheel) {
            if (!root.st || wheel.angleDelta.y === 0) return
            root.st.setBrightness(root.st.brightness + (wheel.angleDelta.y > 0 ? 5 : -5))
            wheel.accepted = true
        }
        property real lastY: 0
        property real acc: 0
        onPressed: function (mouse) { lastY = mouse.y; acc = 0 }
        onPositionChanged: function (mouse) {
            if (!pressed || !root.st) return
            acc += (lastY - mouse.y) / 200
            lastY = mouse.y
            if (Math.abs(acc) >= 0.02) {
                root.st.setBrightness(root.st.brightness + Math.round(acc * 100))
                acc = 0
            }
        }
    }

    Rectangle {
        width: root.circleSize
        height: root.circleSize
        radius: width / 2
        color: MeowColors.surface
        border.width: 1
        border.color: MeowColors.border
    }

    Shape {
        width: root.circleSize
        height: root.circleSize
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
            strokeColor: MeowColors.accentFill
            strokeWidth: Math.max(3, root.rad * 0.035)
            fillColor: "transparent"
            PathAngleArc {
                centerX: root.rad; centerY: root.rad
                radiusX: root.rad * 0.76; radiusY: root.rad * 0.76
                startAngle: 90
                sweepAngle: root.shown * 270
            }
        }
    }

    Text {
        x: 0
        y: root.rad - 38
        width: root.circleSize
        horizontalAlignment: Text.AlignHCenter
        text: "\uf185"                      // sun
        color: MeowColors.accent
        font.family: T.iconFamily
        font.pixelSize: 16
    }
    Text {
        anchors.centerIn: parent
        text: root.st ? ("" + Math.round(root.st.brightness)) : "0"
        color: MeowColors.text
        font.family: T.defaultFont
        font.pixelSize: Math.round(0.2 * root.circleSize)
        font.bold: true
    }

    Text {
        id: labelText
        x: root.circleSize + 12
        anchors.verticalCenter: parent.verticalCenter
        text: "brightness"
        color: MeowColors.muted
        font.family: M.fontMono
        font.pixelSize: 12
        font.letterSpacing: 0.4
    }
}
