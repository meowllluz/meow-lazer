import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Built-in lock screen (State.locked). Fullscreen overlay above everything:
//   background - the currently active wallpaper for this monitor, blurred with a MultiEffect
//                (pure GPU effect; nothing is written into any wallpaper folder), plus a dark wash
//   content    - big clock + date, round avatar, "SESSION LOCKED", password field
//   auth       - PAM (config "login") through Quickshell.Services.Pam; Enter submits, wrong
//                password clears the field and shows a hint; success clears State.locked.
PanelWindow {
    id: lock
    property var st

    readonly property bool locked: st ? st.locked : false
    readonly property string screenName: screen ? screen.name : ""
    readonly property string wpPath: st ? st.wallpaperFor(screenName) : ""

    visible: locked
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-lock"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: locked ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string input: ""
    property string errorText: ""
    property bool authing: false
    property bool shake: false
    property string clockText: ""
    property string dateText: ""

    SystemClock {
        id: tick
        precision: SystemClock.Minutes
    }
    Timer {
        interval: 15000
        running: lock.locked
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var d = new Date()
            lock.clockText = Qt.formatDateTime(d, "HH:mm")
            lock.dateText = Qt.formatDateTime(tick.date, "dddd, d MMMM")
        }
    }
    Connections {
        target: tick
        function onDateChanged() {
            var d = new Date()
            lock.clockText = Qt.formatDateTime(d, "HH:mm")
            lock.dateText = Qt.formatDateTime(d, "dddd, d MMMM")
        }
    }

    PamContext {
        id: pam
        config: "login"
        user: lock.st ? lock.st.userName : ""
        onCompleted: function (result) {
            lock.authing = false
            if (result === PamResult.Success) {
                lock.input = ""
                lock.errorText = ""
                if (lock.st) lock.st.unlock()
            } else {
                lock.input = ""
                lock.errorText = "wrong password"
                lock.shake = true
                shakeAnim.restart()
                Qt.callLater(function () { passInput.forceActiveFocus() })
            }
        }
        onError: function (error) {
            lock.authing = false
            lock.errorText = "auth error: " + PamError.toString(error)
        }
        onPamMessage: {
            // message text / flags live on the context properties; answer the prompt
            if (pam.responseRequired) pam.respond(lock.input)
        }
    }

    function submit() {
        if (lock.authing || lock.input === "") return
        lock.errorText = ""
        lock.authing = true
        if (!pam.start()) {
            lock.authing = false
            lock.errorText = "could not start auth"
        }
    }
    onLockedChanged: {
        if (locked) {
            input = ""
            errorText = ""
            authing = false
            var d = new Date()
            clockText = Qt.formatDateTime(d, "HH:mm")
            dateText = Qt.formatDateTime(tick.date, "dddd, d MMMM")
            Qt.callLater(function () { passInput.forceActiveFocus() })
        } else {
            if (pam.active) pam.abort()
            input = ""
            errorText = ""
        }
    }
    Timer { id: shakeAnim; interval: 420; onTriggered: lock.shake = false }

    // swallow every click / scroll under the lock screen
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        onWheel: function (wheel) { wheel.accepted = true }
        onClicked: passInput.forceActiveFocus()
    }

    // ---- blurred wallpaper (effect only, never touches the files) ----
    // opaque base: the blur effect fades out near the layer edge, so the blurred image is drawn
    // on an over-sized item (margins -90) and whatever still fades shows this dark plate
    Rectangle {
        anchors.fill: parent
        color: "#14110F"
    }
    Item {
        anchors.fill: parent
        anchors.margins: -90
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1.0
            blurMax: 90
            saturation: -0.25
            contrast: -0.1
        }
        Image {
            anchors.fill: parent
            source: lock.wpPath !== "" ? "file://" + lock.wpPath : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
        }
    }
    Rectangle {
        anchors.fill: parent
        color: "#55000000"
    }

    // ---- content ----
    Column {
        id: col
        anchors.centerIn: parent
        spacing: 0

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: lock.clockText
            color: MeowColors.text
            font.family: lock.st ? lock.st.font : M.fontSans
            font.pixelSize: 108
            font.weight: Font.DemiBold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: lock.dateText
            color: MeowColors.muted
            font.family: lock.st ? lock.st.font : M.fontSans
            font.pixelSize: 22
        }

        Item { width: 1; height: 56 }

        RoundImage {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 84
            height: 84
            src: lock.st && lock.st.avatar !== "" ? "file://" + lock.st.avatar : ""
            sourceSize: 168
        }
        Item { width: 1; height: 18 }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "SESSION LOCKED"
            color: MeowColors.accent
            font.family: M.fontMono
            font.pixelSize: 15
            font.letterSpacing: 4
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: (lock.st ? lock.st.userName : "") + "  ·  enter the password to unlock"
            color: MeowColors.muted
            font.family: M.fontMono
            font.pixelSize: 11
        }

        Item { width: 1; height: 26 }

        Rectangle {
            id: field
            anchors.horizontalCenter: parent.horizontalCenter
            width: 380 + (lock.shake ? 8 : 0)
            height: 44
            radius: M.radiusS
            color: MeowColors.bg
            border.width: 1
            border.color: lock.errorText !== "" ? MeowColors.error : (passInput.activeFocus ? MeowColors.accent : MeowColors.border)
            opacity: 0.96
            Behavior on border.color { ColorAnimation { duration: 150 } }
            Behavior on width { NumberAnimation { duration: 420; easing.type: Easing.OutElastic } }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf023"
                color: MeowColors.muted
                font.family: T.iconFamily
                font.pixelSize: 13
            }
            TextInput {
                id: passInput
                x: 44
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 100
                text: lock.input
                onTextChanged: if (text !== lock.input) lock.input = text
                color: MeowColors.text
                font.family: M.fontMono
                font.pixelSize: 15
                echoMode: TextInput.Password
                selectionColor: M.a(MeowColors.accentFill, 0.5)
                clip: true
                focus: true
                enabled: !lock.authing
                Keys.onReturnPressed: lock.submit()
                Keys.onEnterPressed: lock.submit()
            }
            Text {
                anchors.left: parent.left
                anchors.leftMargin: 44
                anchors.verticalCenter: parent.verticalCenter
                visible: passInput.text === ""
                text: lock.authing ? "checking..." : "password"
                color: MeowColors.muted
                font.family: M.fontMono
                font.pixelSize: 13
            }
            Rectangle {
                id: go
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                width: 72
                height: 32
                radius: M.radiusXs
                color: goMa.containsMouse ? MeowColors.surface2 : "transparent"
                border.width: 1
                border.color: goMa.containsMouse ? MeowColors.accent : MeowColors.border
                Text {
                    anchors.centerIn: parent
                    text: "unlock"
                    color: goMa.containsMouse ? MeowColors.accent : MeowColors.text
                    font.family: M.fontMono
                    font.pixelSize: 11
                }
                MouseArea {
                    id: goMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: lock.submit()
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8
            text: lock.errorText
            visible: lock.errorText !== ""
            color: MeowColors.error
            font.family: M.fontMono
            font.pixelSize: 12
        }
    }
}
