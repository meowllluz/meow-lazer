import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Tokens.js" as T

// ToolbarButton tooltips (osu.Game/Overlays/Toolbar/ToolbarButton.cs):
//   tooltipContainer anchored to the opposite bottom corner of the button, Position (±5, 5)
//   (TopLeft tooltips: left edge at button left + 5; TopRight: right edge at button right - 5)
//   tooltip1 = OsuFont size 22 Bold with shadow, tooltip2 = default body size with shadow
//   FadeIn 200 OutQuint on hover, FadeOut 100 on hover lost / click
// X/y arrive in screen pixels (the bar is scaled), so the layout is converted back to the
// 40 px osu coordinate space here and scaled again.
PanelWindow {
    id: host
    property var st

    visible: st.tooltip !== null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-tooltip"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors { top: true; left: true; right: true }
    margins.top: T.barPx + Math.round(5 * T.uiScale)
    implicitHeight: Math.round(70 * T.uiScale)

    Item {
        width: host.width / T.uiScale
        height: 70
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }

        Column {
            id: col
            spacing: 0
            x: host.st && host.st.tooltip
               ? (host.st.tooltip.right ? host.st.tooltip.x / T.uiScale - col.width
                                         : host.st.tooltip.x / T.uiScale)
               : 0
            opacity: host.visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } }

            Item {
                width: Math.max(mainText.implicitWidth, subText.implicitWidth)
                height: mainText.implicitHeight
                Text {
                    x: 0
                    y: 2
                    text: mainText.text
                    color: "#000000"
                    opacity: 0.35
                    font.family: mainText.font.family
                    font.pixelSize: mainText.font.pixelSize
                    font.bold: true
                }
                Text {
                    id: mainText
                    x: 0
                    y: 0
                    text: host.st && host.st.tooltip ? host.st.tooltip.main : ""
                    color: "#ffffff"
                    font.family: host.st ? host.st.font : T.defaultFont
                    font.pixelSize: 22
                    font.bold: true
                }
            }
            Item {
                visible: subText.text !== ""
                width: Math.max(mainText.implicitWidth, subText.implicitWidth)
                height: subText.implicitHeight
                Text {
                    x: 0
                    y: 2
                    text: subText.text
                    color: "#000000"
                    opacity: 0.35
                    font.family: subText.font.family
                    font.pixelSize: subText.font.pixelSize
                }
                Text {
                    id: subText
                    x: 0
                    y: 0
                    text: host.st && host.st.tooltip ? (host.st.tooltip.sub || "") : ""
                    color: "#ffffff"
                    font.family: host.st ? host.st.font : T.defaultFont
                    font.pixelSize: 16
                }
            }
        }
    }
}
