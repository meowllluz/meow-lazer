import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../Theme/Meow.js" as M
import "../Theme/OsColors.js" as Os
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Now playing card (top-right, 420x148): ink plate, hairline border, cover tile on the left,
// mono tag, title/artist, hairline progress with accent fill (hover thickens, click seeks),
// elapsed / total time, controls (shuffle / prev / play / next).
// PopIn: FadeIn(500) + ScaleTo(1, OutElasticHalf); PopOut: FadeOut(500) + ScaleTo(0.9).
// Track metadata comes from MPRIS (Quickshell.Services.Mpris); without a player the osu!
// placeholders "Nothing to play" are shown.
PanelWindow {
    id: win
    property var st
    readonly property bool open: st ? st.playerOpen : false
    property bool shown: false

    onOpenChanged: {
        if (open) {
            hideTimer.stop()
            shown = true
            fade.run(1, 500, E.outQuint)
            dim.run(0.5, 500, E.outQuint)
            zoom.run(1, 500, E.outElasticHalf)
        } else if (shown) {
            fade.run(0, 500, E.outQuint)
            dim.run(0, 500, E.outQuint)
            zoom.run(0.9, 500, E.outQuint)
            hideTimer.restart()
        }
    }
    visible: shown
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "meow-lazer-nowplaying"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors { top: true; left: true; right: true; bottom: true }
    margins.top: T.barPx

    OsuAnim { id: fade; curve: E.outQuint; to: 0; from: 0 }
    // OsuGame.cs updateBlockingOverlayFade(): ScreenContainer.FadeColour(
    //     visibleBlockingOverlays.Any() ? OsuColour.Gray(0.5f) : White, 500, OutQuint)
    // Gray(0.5f) == black at 50% alpha; the screen behind a blocking overlay dims in 500 OutQuint.
    OsuAnim { id: dim; curve: E.outQuint; to: 0; from: 0 }
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: dim.value
    }
    OsuAnim { id: zoom; curve: E.outQuint; from: 0.9; to: 0.9 }
    Timer { id: hideTimer; interval: 540; onTriggered: win.shown = false }

    // active MPRIS player: the one currently playing, else the first one
    readonly property var player: {
        var vals = Mpris.players.values
        for (var i = 0; i < vals.length; i++)
            if (vals[i].playbackState === MprisPlaybackState.Playing) return vals[i]
        return vals.length > 0 ? vals[0] : null
    }
    property bool shuffleOn: true

    // MPRIS position is only pushed when the player feels like it; interpolate locally while
    // playing and resync whenever the player reports a new position.
    property real shownPosition: 0
    property double posStamp: 0
    function resyncPosition() {
        if (!win.player) return
        win.posStamp = Date.now()
        win.shownPosition = win.player.position
    }
    Connections {
        target: win.player
        function onPositionChanged() { win.resyncPosition() }
        function onIsPlayingChanged() { win.resyncPosition() }
    }
    onPlayerChanged: resyncPosition()
    Timer {
        interval: 200
        repeat: true
        running: win.visible && win.player !== null && win.player.isPlaying
        onTriggered: {
            var p = win.player
            if (!p) return
            var est = win.shownPosition + (Date.now() - win.posStamp) / 1000
            var act = p.position
            if (Math.abs(act - est) > 1.5 || act < win.shownPosition - 0.5) {
                win.posStamp = Date.now()
                win.shownPosition = act
            } else {
                win.shownPosition = Math.max(est, act > est ? act : est)
            }
        }
    }

    Item {
        width: win.width / T.uiScale
        height: win.height / T.uiScale
        transform: Scale { origin.x: 0; origin.y: 0; xScale: T.uiScale; yScale: T.uiScale }

        // BlockScreenWideMouse: click outside hides the overlay
        MouseArea {
            anchors.fill: parent
            onClicked: if (win.st) win.st.playerOpen = false
        }

        // player card: top-right ink plate with a hairline border (Meow Linux line-art):
        // cover tile + mono tag + title/artist + hairline progress + controls
        Item {
            id: drag
            x: parent.width - width - 14
            y: 14
            width: 420
            height: 148
            opacity: fade.value
            scale: zoom.value
            transformOrigin: Item.Center

            Rectangle {
                id: playerContainer
                anchors.fill: parent
                radius: M.radiusM
                color: MeowColors.bg
                border.width: 1
                border.color: MeowColors.border
                clip: true

                // cover tile (left)
                Rectangle {
                    x: 16
                    y: 16
                    width: 96
                    height: 96
                    radius: M.radiusS
                    color: MeowColors.surface
                    border.width: 1
                    border.color: MeowColors.border
                    clip: true
                    Image {
                        anchors.fill: parent
                        anchors.margins: 1
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        source: win.player && win.player.trackArtUrl ? win.player.trackArtUrl : ""
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !(win.player && win.player.trackArtUrl)
                        text: "\uf075a"
                        color: MeowColors.muted
                        font.family: T.iconFamily
                        font.pixelSize: 26
                    }
                }

                // text block
                Text {
                    x: 128
                    y: 18
                    text: "now playing"
                    color: MeowColors.muted
                    font.family: M.fontMono
                    font.pixelSize: 10
                }
                Text {
                    id: titleText
                    x: 128
                    y: 36
                    width: parent.width - 128 - 16
                    text: win.player && win.player.trackTitle ? win.player.trackTitle : "nothing to play"
                    color: MeowColors.text
                    elide: Text.ElideRight
                    font.family: M.fontSans
                    font.pixelSize: 19
                    font.bold: true
                }
                Text {
                    x: 128
                    y: 62
                    width: parent.width - 128 - 16
                    text: win.player && win.player.trackArtist ? win.player.trackArtist : ""
                    color: MeowColors.muted
                    elide: Text.ElideRight
                    font.family: M.fontSans
                    font.pixelSize: 14
                }

                // progress: material-style wavy line - a sine wave along the bar, accent up to
                // the played part, hairline border after it; amplitude grows on hover, click seeks
                Item {
                    id: progress
                    x: 128
                    y: 80
                    width: parent.width - 128 - 16
                    height: 24
                    readonly property real value: win.player && win.player.length > 0
                        ? Math.max(0, Math.min(1, win.shownPosition / win.player.length)) : 0
                    property real phase: 0
                    property real amp: 2.0
                    Behavior on amp { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                    Timer {
                        interval: 33
                        repeat: true
                        running: win.player ? win.player.isPlaying : false
                        onTriggered: {
                            progress.phase += 0.12
                            wave.requestPaint()
                        }
                    }
                    onValueChanged: wave.requestPaint()
                    onAmpChanged: wave.requestPaint()

                    Canvas {
                        id: wave
                        anchors.fill: parent
                        renderStrategy: Canvas.Cooperative
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()
                            var w = width
                            var h = height
                            var mid = h / 2
                            var amp = progress.amp
                            var wl = 16.0
                            function stroke(x0, x1, color) {
                                ctx.beginPath()
                                var first = true
                                for (var x = x0; x <= x1; x += 1.5) {
                                    var y = mid + Math.sin((x / wl) * 2 * Math.PI + progress.phase) * amp
                                    if (first) { ctx.moveTo(x, y); first = false } else ctx.lineTo(x, y)
                                }
                                ctx.strokeStyle = color
                                ctx.lineWidth = 2.2
                                ctx.lineCap = "round"
                                ctx.stroke()
                            }
                            stroke(0, w, MeowColors.border)
                            var px = w * progress.value
                            if (progress.value > 0.004) {
                                ctx.save()
                                ctx.beginPath()
                                ctx.rect(0, 0, px, h)
                                ctx.clip()
                                stroke(0, w, MeowColors.accentFill)
                                ctx.restore()
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: progress.amp = 4.2
                        onExited: progress.amp = 2.0
                        onPressed: function (mouse) {
                            if (win.player && win.player.canSeek && win.player.length > 0)
                                win.player.position = (mouse.x / width) * win.player.length
                        }
                    }
                }
                Text {
                    x: 128
                    y: 102
                    text: win.fmt(win.shownPosition) + " / " + win.fmt(win.player ? win.player.length : 0)
                    color: MeowColors.muted
                    font.family: M.fontMono
                    font.pixelSize: 10
                }

                // controls
                Row {
                    x: 128
                    y: 116
                    spacing: 4
                    IconButton {
                        glyph: "\uf074"
                        hoverColour: M.a(MeowColors.accent, 0.18)
                        flashColour: M.a(MeowColors.accent, 0.35)
                        iconColour: win.shuffleOn ? MeowColors.accent : MeowColors.muted
                        onClicked: {
                            win.shuffleOn = !win.shuffleOn
                            if (win.player && win.player.shuffleSupported)
                                win.player.shuffle = win.shuffleOn
                        }
                    }
                    IconButton {
                        glyph: "\uf048"
                        hoverColour: M.a(MeowColors.accent, 0.18)
                        flashColour: M.a(MeowColors.accent, 0.35)
                        iconColour: MeowColors.text
                        enabled: win.player !== null
                        onClicked: if (win.player) win.player.previous()
                    }
                    IconButton {
                        glyph: win.player && win.player.isPlaying ? "\u{f28c}" : "\uf01d"
                        hoverColour: M.a(MeowColors.accent, 0.18)
                        flashColour: M.a(MeowColors.accent, 0.35)
                        iconColour: MeowColors.accent
                        enabled: win.player !== null && win.player.canTogglePlaying
                        onClicked: if (win.player) win.player.togglePlaying()
                    }
                    IconButton {
                        glyph: "\uf051"
                        hoverColour: M.a(MeowColors.accent, 0.18)
                        flashColour: M.a(MeowColors.accent, 0.35)
                        iconColour: MeowColors.text
                        enabled: win.player !== null
                        onClicked: if (win.player) win.player.next()
                    }
                }
            }
        }
    }

    function fmt(sec) {
        var s = Math.max(0, Math.floor(sec || 0))
        return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2)
    }
}
