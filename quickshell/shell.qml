import QtQuick
import Quickshell
import "State"
import "Bar"
import "Launcher"
import "Drawers"
import "Player"
import "Osd"
import "Notifications"
import "Wallpaper"

ShellRoot {
    id: root

    State { id: shellState }

    Variants {
        model: Quickshell.screens
        delegate: Wallpaper {
            required property var modelData
            screen: modelData
            st: shellState
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: DesktopClock {
            required property var modelData
            screen: modelData
            st: shellState
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: DesktopVisualizer {
            required property var modelData
            screen: modelData
            st: shellState
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: HotCorner {
            required property var modelData
            screen: modelData
            st: shellState
            corner: "top-left"
        }
    }
    Variants {
        model: Quickshell.screens
        delegate: HotCorner {
            required property var modelData
            screen: modelData
            st: shellState
            corner: "top-right"
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Bar {
            required property var modelData
            screen: modelData
            st: shellState
        }
    }

    BarGradient { st: shellState }
    SettingsDrawer { st: shellState }
    NotificationsDrawer { st: shellState }
    NowPlaying { st: shellState }
    Launcher { st: shellState }
    Osd { st: shellState }
    LayoutOsd { st: shellState }
    SessionOsd { st: shellState }

    // lock screen on every monitor (each window has its own password field; whichever has the
    // keyboard unlocks State.locked for all of them)
    Variants {
        model: Quickshell.screens
        delegate: LockScreen {
            required property var modelData
            screen: modelData
            st: shellState
        }
    }
    UserMenu { st: shellState }
    NotificationHost { st: shellState }
    SunDim { st: shellState }
}
