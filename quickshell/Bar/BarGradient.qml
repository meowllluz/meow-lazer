import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Theme/Meow.js" as M
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Toolbar.cs ToolbarBackground.gradientBackground:
//   Box, RelativeSizeAxes X, Anchor BottomLeft, Height 80,
//   ColourInfo.GradientVertical(Gray(0).Opacity(0.7), Gray(0).Opacity(0)) - dark at top -> transparent;
//   FadeIn 2500 OutQuint while the toolbar is hovered, FadeOut 200 OutQuint otherwise.
// It extends outside the toolbar (80 px tall box vs a 40 px bar), so it lives in its own
// input-transparent overlay window right below the bar.
PanelWindow {
    id: grad
    property var st

    anchors { top: true; left: true; right: true }
    margins.top: T.barPx
    implicitHeight: Math.round(80 * T.uiScale)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-bar-gradient"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    // empty input region: the gradient never steals clicks
    mask: Region { width: 0; height: 0 }

    OsuAnim { id: fade; curve: E.outQuint; to: 0; from: 0 }

    Connections {
        target: grad.st ? grad.st : null
        function onBarHoveredChanged() {
            if (!grad.st) return
            if (grad.st.barHovered) fade.run(1, 2500, E.outQuint)
            else fade.run(0, 200, E.outQuint)
        }
    }

    Rectangle {
        anchors.fill: parent
        opacity: fade.value
        gradient: Gradient {
            GradientStop { position: 0.0; color: M.a(MeowColors.bg, 0.75) }
            GradientStop { position: 1.0; color: M.a(MeowColors.bg, 0.0) }
        }
    }
}
