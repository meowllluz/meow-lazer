import QtQuick
import "../Theme/OsColors.js" as Os
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E

// osu!lazer IconButton (osu.Game/Graphics/UserInterface/IconButton.cs) : OsuAnimatedButton
//   DEFAULT_BUTTON_SIZE = 30; icon 18x18
//   OsuAnimatedButton: hover overlay Box (additive) FadeIn/FadeOut 500 OutQuint;
//     click: hover.FlashColour(FlashColour, 800, OutQuint) (+ FadeOutFromOne(1600) when not hovered);
//     mousedown: Content.ScaleTo(0.75, 2000, OutQuint); mouseup: ScaleTo(1, 1000, OutElastic)
//   IconButton: icon colour fades to IconHoverColour on hover (500 OutQuint) and back on exit.
//   NowPlayingOverlay.MusicIconButton: HoverColour = YellowDark.Opacity(0.6), FlashColour = Yellow.
Item {
    id: root
    property string glyph: ""
    property real iconSize: 18
    property real iconScale: 1
    property real buttonScale: 1
    property color iconColour: "#ffffff"
    property color iconHoverColour: "#ffffff"
    property color hoverColour: "#1affffff"   // default HoverColour White.Opacity(0.1) additive ~= 0.1 white
    property color flashColour: "#4dffffff"   // default FlashColour White.Opacity(0.3)
    property bool enabled: true
    signal clicked()

    implicitWidth: 30
    implicitHeight: 30
    opacity: enabled ? 1 : 0.35

    OsuAnim { id: hover; curve: E.outQuint; to: 0; from: 0 }
    OsuAnim { id: flash; curve: E.outQuint; to: 0; from: 0 }
    OsuAnim { id: bounce; curve: E.outQuad; to: 1; from: 1 }
    OsuAnim { id: iconTint; curve: E.outQuint; to: 0; from: 0 }

    Item {
        anchors.fill: parent
        scale: bounce.value * root.buttonScale

        // hover overlay (additive colour) - drawn above the icon
        Rectangle {
            anchors.fill: parent
            color: root.hoverColour
            opacity: hover.value
        }
        Rectangle {
            anchors.fill: parent
            color: root.flashColour
            opacity: flash.value
        }
        Text {
            anchors.centerIn: parent
            text: root.glyph
            color: root.iconColour
            font.family: T.iconFamily
            font.pixelSize: Math.round(root.iconSize * root.iconScale)
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onEntered: hover.run(1, 500, E.outQuint)
        onExited: hover.run(0, 500, E.outQuint)
        onPressed: bounce.run(0.75, 2000, E.outQuint)
        onReleased: bounce.run(1, 1000, E.outElastic)
        onClicked: {
            flash.jump(1)
            flash.run(0, 800, E.outQuint)
            root.clicked()
        }
    }
}
