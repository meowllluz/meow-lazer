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
        interval: 200
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.update()
    }

    function rotateTo(anim, rot) {
        if (anim.value >= 720) anim.jump(((anim.value % 360) + 360) % 360)
        var cur = ((anim.value % 360) + 360) % 360
        if (Math.abs(cur - rot) > 180) {
            // completing a rotation: animate forward, then the value lands at rot + 360*n
            var target = rot
            while (target < cur) target += 360
            anim.run(target, 320, E.outElastic)
        } else {
            anim.run(rot, 320, E.outElastic)
        }
    }

    function update() {
        var now = new Date()
        var secondFractional = now.getSeconds() / 60
        var minuteFractional = (now.getMinutes() + secondFractional) / 60
        var hourFractional = ((minuteFractional + now.getHours()) % 12) / 12
        rotateTo(hourAnim, hourFractional * 360 - 90)
        rotateTo(minuteAnim, minuteFractional * 360 - 90)
        rotateTo(secondAnim, secondFractional * 360 - 90)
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
