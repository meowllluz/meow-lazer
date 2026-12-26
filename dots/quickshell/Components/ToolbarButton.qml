import QtQuick
import "../Theme/OsColors.js" as Os
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E

// osu!lazer ToolbarButton — osu.Game/Overlays/Toolbar/ToolbarButton.cs (+ ToolbarOverlayToggleButton)
//   ButtonContent = 40 wide x toolbar height, Padding 3 (ruleset buttons: bottom 5)
//   BackgroundContent: CornerRadius 6, CornerExponent 3
//     HoverBackground = Gray(80).Opacity(180) additive, FadeIn 300 OutQuint / FadeOut 200 Out
//     flashBackground = White.Opacity(100) additive, FadeIn 50 then FadeOutFromOne 800 OutQuint
//     stateBackground (ToolbarOverlayToggleButton) = Carmine.Opacity(180) additive on top,
//       FadeIn/FadeOut 200 OutQuint while the overlay owned by the button is open
//   IconContainer = 20x20
//   tooltip: FadeIn 200 OutQuint on hover, FadeOut 100 on hover lost / on click
Item {
    id: root
    property var st
    property string glyph: ""
    property bool active: false           // ruleset tab active (icon turns #00FFAA)
    property bool toggled: false          // overlay open -> Carmine stateBackground
    property color idleColor: Os.idleIcon
    property color activeColor: Os.activeRuleset
    // RulesetButton sets ButtonContent.Padding.Bottom = 5 (other buttons: 3)
    property int padBottom: 3
    property string tooltipMain: ""
    property string tooltipSub: ""
    property bool tooltipRight: false
    // ToolbarButton: 300/200 OutQuint/Out; ToolbarClock: 200/200
    property int hoverInMs: 300
    property int hoverOutMs: 200
    signal clicked()

    implicitHeight: T.barHeight

    OsuAnim { id: hover; curve: E.outQuint; to: 0; from: 0 }
    OsuAnim { id: flash; curve: E.outQuint; to: 0; from: 0 }
    OsuAnim { id: state; curve: E.outQuint; to: 0; from: 0 }
    onToggledChanged: state.run(toggled ? 1 : 0, 200, E.outQuint)

    Timer {
        id: flashOut
        interval: 50
        onTriggered: flash.run(0, 800, E.outQuint)
    }

    // BackgroundContent (margin 3, radius 6, squircle exp 3 in lazer)
    Rectangle {
        x: 3
        y: 3
        width: root.width - 6
        height: root.height - 6 - (root.padBottom - 3)
        radius: 6
        color: "#ffffff"
        opacity: Math.min(1, hover.value * Os.hoverWhite + flash.value * Os.flashWhite)
    }
    // stateBackground (Carmine additive, drawn on top of hover/flash)
    Rectangle {
        x: 3
        y: 3
        width: root.width - 6
        height: root.height - 6 - (root.padBottom - 3)
        radius: 6
        color: Os.carmineAdd
        opacity: state.value
    }

    Text {
        visible: root.glyph !== ""
        anchors.centerIn: parent
        text: root.glyph
        color: root.active ? root.activeColor : root.idleColor
        font.family: T.iconFamily
        font.pixelSize: T.iconSize
    }

    // extra content (ruleset icon, music bar, user text/avatar, badge)
    default property alias content: layer.data
    Item {
        id: layer
        anchors.fill: parent
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: {
            hover.run(1, root.hoverInMs, E.outQuint)
            if (root.st && root.tooltipMain !== "") {
                var p = root.mapToItem(null, 0, 0)
                root.st.showTooltip(root.tooltipMain, root.tooltipSub,
                    root.tooltipRight ? p.x + root.width * T.uiScale - 5 * T.uiScale : p.x + 5 * T.uiScale,
                    root.tooltipRight)
            }
        }
        onExited: {
            hover.run(0, root.hoverOutMs, E.outQuad)
            if (root.st) root.st.hideTooltip()
        }
        onClicked: {
            if (root.st) root.st.hideTooltip()
            flash.jump(1)          // FadeIn(50)
            flashOut.restart()
            root.clicked()
        }
    }
}
