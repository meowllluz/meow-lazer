import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../Theme/OsColors.js" as Os
import "../Theme/Tokens.js" as T
import "../Theme/OsEasing.js" as E
import "../Components"

// osu.Game/Overlays/NowPlayingOverlay.cs
//   player_width 400, player_height 130, transition_length 500, progress_height 10,
//   bottom_black_area_height 55, margin 10; Masking CornerRadius 5; shadow black 0.157 r5.
//   title: MarqueeContainer TopCentre, Position (0, 40), OsuFont size 25 italics, white;
//   artist: TopCentre (0, 45), size 15 Bold italics;
//   controls container: height 55 anchored bottom with Padding.Bottom = progress_height(10):
//     shuffle (CentreLeft, x = 55/2 = 27.5) / prev, play(Scale 1.4, IconScale 1.4), next (spacing 5) /
//     playlist (CentreRight, x = -27.5); IconButton 30x30, icon 18;
//     MusicIconButton: HoverColour YellowDark@0.6, FlashColour Yellow; shuffle yellow when on;
//   progress bar: Height progress_height/2 = 5, FillColour Yellow, BackgroundColour YellowDarker@0.5;
//     hover -> ResizeHeightTo(progress_height=10, 500, OutQuint);
//   background: cover sprite Colour Gray(150) + bottom black area 55 @ Black.Opacity(0.5);
//   PopIn: FadeIn(500, OutQuint) + dragContainer.ScaleTo(1, 500, OutElasticHalf);
//   PopOut: FadeOut(500, OutQuint) + ScaleTo(0.9, 500, OutQuint).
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
    WlrLayershell.namespace: "dots-nowplaying"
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

        // dragContainer at Margin 10, anchored top-right, 400 x 130
        Item {
            id: drag
            x: parent.width - 400 - 10
            y: 10
            width: 400
            height: 130
            opacity: fade.value
            scale: zoom.value
            transformOrigin: Item.Center

            Rectangle {
                id: playerContainer
                anchors.fill: parent
                radius: 5
                clip: true
                color: "#1e1e1e"
                border.width: 0

                // cover art (Background: sprite Fill, Colour Gray(150))
                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    source: win.player && win.player.trackArtUrl ? win.player.trackArtUrl : ""
                }
                // Gray(150) multiply: 150/255 = 0.588 -> black overlay 0.412
                Rectangle {
                    anchors.fill: parent
                    color: "#000000"
                    opacity: 0.412
                }
                // bottom black area: height 55, Black.Opacity(0.5)
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 55
                    color: "#80000000"
                }

                // title: anchor TopCentre, origin BottomCentre, position (0, 40); 25 italics
                Text {
                    id: titleText
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 40 - height
                    text: win.player && win.player.trackTitle ? win.player.trackTitle : "Nothing to play"
                    color: "#ffffff"
                    font.family: win.st ? win.st.font : T.defaultFont
                    font.pixelSize: 25
                    font.italic: true
                }
                // artist: anchor TopCentre (0, 45); 15 Bold italics
                Text {
                    id: artistText
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 45
                    text: win.player && win.player.trackArtist ? win.player.trackArtist : "Nothing to play"
                    color: "#ffffff"
                    font.family: win.st ? win.st.font : T.defaultFont
                    font.pixelSize: 15
                    font.bold: true
                    font.italic: true
                }

                // controls: 55 high band at the bottom, inner area 45 high (Padding.Bottom = 10)
                Item {
                    x: 0
                    y: 130 - 55
                    width: 400
                    height: 45

                    IconButton {
                        x: 27.5 - 15
                        y: (45 - 30) / 2
                        glyph: "\uf074"                     // fa-shuffle
                        hoverColour: Os.a(Os.yellowDark, 0.6)
                        flashColour: Os.a(Os.yellow, 0.6)
                        iconColour: win.shuffleOn ? Os.yellow : "#ffffff"
                        onClicked: {
                            win.shuffleOn = !win.shuffleOn
                            if (win.player && win.player.shuffleSupported)
                                win.player.shuffle = win.shuffleOn
                        }
                    }
                    Row {
                        x: (400 - 100) / 2
                        y: (45 - 30) / 2
                        spacing: 5
                        IconButton {
                            glyph: "\uf048"                 // fa-step-backward
                            hoverColour: Os.a(Os.yellowDark, 0.6)
                            flashColour: Os.a(Os.yellow, 0.6)
                            enabled: win.player !== null
                            onClicked: if (win.player) win.player.previous()
                        }
                        IconButton {
                            glyph: win.player && win.player.isPlaying ? "\u{f28c}" : "\uf01d"
                            buttonScale: 1.4
                            iconScale: 1.4
                            hoverColour: Os.a(Os.yellowDark, 0.6)
                            flashColour: Os.a(Os.yellow, 0.6)
                            enabled: win.player !== null && win.player.canTogglePlaying
                            onClicked: if (win.player) win.player.togglePlaying()
                        }
                        IconButton {
                            glyph: "\uf051"                 // fa-step-forward
                            hoverColour: Os.a(Os.yellowDark, 0.6)
                            flashColour: Os.a(Os.yellow, 0.6)
                            enabled: win.player !== null
                            onClicked: if (win.player) win.player.next()
                        }
                    }
                    IconButton {
                        x: 400 - 27.5 - 15
                        y: (45 - 30) / 2
                        glyph: "\u{f035c}"                  // md-menu (FontAwesome.Solid.Bars)
                        hoverColour: Os.a(Os.yellowDark, 0.6)
                        flashColour: Os.a(Os.yellow, 0.6)
                    }
                }

                // HoverableProgressBar: Height progress_height/2 = 5; hover 500 OutQuint -> 10
                Item {
                    id: progress
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 5
                    readonly property real value: win.player && win.player.length > 0
                        ? Math.max(0, Math.min(1, win.shownPosition / win.player.length)) : 0

                    OsuAnim { id: barHeightAnim; curve: E.outQuint; from: 5; to: 5 }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: barHeightAnim.value
                        color: Os.a(Os.yellowDarker, 0.5)      // BackgroundColour YellowDarker.Opacity(0.5)
                        Rectangle {
                            width: parent.width * progress.value
                            height: parent.height
                            color: Os.yellow                    // FillColour colours.Yellow
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        anchors.topMargin: -5
                        hoverEnabled: true
                        onEntered: barHeightAnim.run(10, 500, E.outQuint)
                        onExited: barHeightAnim.run(5, 500, E.outQuint)
                        onPressed: function (mouse) {
                            if (win.player && win.player.canSeek && win.player.length > 0)
                                win.player.position = (mouse.x / width) * win.player.length
                        }
                    }
                }
            }
        }
    }
}
