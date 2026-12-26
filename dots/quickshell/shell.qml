import QtQuick
import Quickshell
import "State"
import "Bar"
import "Launcher"
import "Osd"
import "Notifications"
import "Settings"

ShellRoot {
    id: root

    State { id: st }

    Variants {
        model: Quickshell.screens
        delegate: Bar {
            required property var modelData
            screen: modelData
            st: st
        }
    }

    Launcher { st: st }
    SettingsWindow { st: st }
    Osd { st: st }
    NotificationHost { st: st }
}
