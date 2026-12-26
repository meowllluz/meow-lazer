import QtQuick
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// osu.Game/Overlays/Toolbar/AnalogClockDisplay.cs
//   Size = 22; ring: BorderThickness 2, white
//   hands: hour 0.34 of width, minute 0.48, thickness 2.4 (white, border 0.7 Gray2)
//          second: width 0.66, height 2.4*0.7, PinkLight, pivot offset Height*2 from left
//   centre dot: 2.4 white + 1.68 PinkLight
//   rotation = fraction * 360 - 90, RotateTo(..., 320, Easing.OutElastic)
Item {
    id: root
    implicitWidth: 22
    implicitHeight: 22

    OsuAnim { id: hourAnim; curve: E.outElastic; to: 0; from: 0 }
    OsuAnim { id: minuteAnim; curve: E.outElastic; to: 0; from: 0 }
    OsuAnim { id: secondAnim; curve: E.outElastic; to: 0; from: 0 }

    Timer {
        interval: 100
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.update()
    }

    // The hands carry continuous, monotonic angles (degrees since midnight, growing all day):
    // second = 6°/s, minute = 0.1°/s, hour = 1/120°/s; rotation is taken mod 360 by Qt.
    // The old code wrapped the value on each 360 and then animated from the wrapped value,
    // which is why the second hand sometimes spun a full extra turn. Only a real date change
    // (midnight) jumps without animating.
    property int lastSec: -1

    function update() {
        var now = new Date()
        var s = now.getHours() * 3600 + now.getMinutes() * 60 + now.getSeconds()
        if (s === lastSec) return
        var fresh = lastSec < 0
        var wrapped = !fresh && s < lastSec - 40000
        lastSec = s
        var secDeg = s * 6 - 90
        var minDeg = s * 0.1 - 90
        var hourDeg = s * (360 / 43200) - 90
        if (fresh || wrapped) {
            secondAnim.jump(secDeg)
            minuteAnim.jump(minDeg)
            hourAnim.jump(hourDeg)
        } else {
            secondAnim.run(secDeg, 320, E.outElastic)
            minuteAnim.run(minDeg, 320, E.outElastic)
            hourAnim.run(hourDeg, 320, E.outElastic)
        }
    }

    // ring (CircularContainer with BorderThickness 2)
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: MeowColors.text
    }

    // hour hand: LargeHand(0.34)
    Item {
        anchors.centerIn: parent
        width: 0
        height: 0
        rotation: hourAnim.value
        Rectangle {
            x: 0
            y: -1.2
            width: root.width * 0.34
            height: 2.4
            radius: 1.2
            color: MeowColors.text
            border.width: 0.7
            border.color: MeowColors.bg
        }
    }
    // minute hand: LargeHand(0.48)
    Item {
        anchors.centerIn: parent
        width: 0
        height: 0
        rotation: minuteAnim.value
        Rectangle {
            x: 0
            y: -1.2
            width: root.width * 0.48
            height: 2.4
            radius: 1.2
            color: MeowColors.text
            border.width: 0.7
            border.color: MeowColors.bg
        }
    }
    // second hand: SecondHand (OriginPosition = (Height*2, Height/2))
    Item {
        anchors.centerIn: parent
        width: 0
        height: 0
        rotation: secondAnim.value
        Rectangle {
            x: -2.4 * 0.7 * 2
            y: -2.4 * 0.7 / 2
            width: root.width * 0.66
            height: 2.4 * 0.7
            radius: height / 2
            color: MeowColors.accent
        }
    }
    // CentreCircle
    Rectangle {
        anchors.centerIn: parent
        width: 2.4
        height: 2.4
        radius: 1.2
        color: MeowColors.text
    }
    Rectangle {
        anchors.centerIn: parent
        width: 2.4 * 0.7
        height: 2.4 * 0.7
        radius: width / 2
        color: MeowColors.accent
    }
}
