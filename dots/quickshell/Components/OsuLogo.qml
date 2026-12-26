import QtQuick
import "../Theme/Palette.js" as P
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E

// osu!lazer OsuLogo — beat pulse + hover elastic scale + bounce on press.
// OsuLogo.cs: beat  ScaleTo(1 - 0.02*amp, 60, Out) -> ScaleTo(1, beatLength*2, OutQuint)
//             hover 1.1 / 500 OutElastic, mousedown 0.9 / 1000 Out, mouseup 1 / 500 OutElastic
Item {
    id: logo
    property var st
    property real size: 36
    property real beatLength: 1000
    property real amplitude: 1
    signal clicked()

    implicitWidth: size
    implicitHeight: size
    scale: hover.value * bounce.value * beat.value

    property bool hovered: false

    OsuAnim { id: hover; curve: E.outElastic; to: 1; from: 1 }
    OsuAnim { id: bounce; curve: E.outQuad; to: 1; from: 1 }
    OsuAnim { id: beat; curve: E.outQuint; to: 1; from: 1 }
    OsuAnim { id: flash; curve: E.outExpo; to: 0; from: 0 }

    function pulse() {
        beat.run(1 - 0.02 * amplitude, 60, E.outQuad)
        backTimer.restart()
    }
    Timer {
        id: backTimer
        interval: 60
        onTriggered: beat.run(1, logo.beatLength * 2, E.outQuint)
    }
    Timer {
        interval: logo.beatLength
        repeat: true
        running: true
        onTriggered: logo.pulse()
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: P.osuPink }      // #ff66ab
            GradientStop { position: 1.0; color: P.osuPinkDark }  // #cc5289
        }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "#ffffff"
            opacity: flash.value
        }
        Text {
            anchors.centerIn: parent
            text: "osu!"
            color: "white"
            font.family: logo.st ? logo.st.font : T.defaultFont
            font.bold: true
            font.pixelSize: Math.round(logo.size * 0.34)
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: { logo.hovered = true; hover.run(1.1, 500, E.outElastic) }
        onExited: { logo.hovered = false; hover.run(1, 500, E.outElastic) }
        onPressed: bounce.run(0.9, 1000, E.outQuad)
        onReleased: bounce.run(1, 500, E.outElastic)
        onClicked: {
            flash.jump(0.4)
            flash.run(0, 1500, E.outExpo)
            logo.clicked()
        }
    }
}
