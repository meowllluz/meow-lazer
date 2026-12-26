import QtQuick

// The four ruleset icons from the osu! toolbar (20x20, measured off a lazer screenshot):
//   osu!:   ring (stroke 2) + filled inner disc r 6.8
//   taiko:  ring + inner circle (r 6.5, stroke 2) + centre bar 2.7x7.5
//   catch:  ring + three dots r 1.7 at (8.6,6.6) (12.4,10) (8.6,13.4)
//   mania:  ring + three bars: sides 2x6.1, centre 2.7x12.9
// (lazer ships these as a proprietary icon font, so they are redrawn here)
Canvas {
    id: canvas
    property string kind: "osu"
    property color color: "#ffffff"

    implicitWidth: 20
    implicitHeight: 20

    onColorChanged: requestPaint()
    onKindChanged: requestPaint()
    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.strokeStyle = color
        ctx.fillStyle = color
        ctx.lineWidth = 2
        // outer ring: outer diameter 20, stroke 2 -> radius 9
        ctx.beginPath()
        ctx.arc(10, 10, 9, 0, Math.PI * 2)
        ctx.stroke()

        if (kind === "osu") {
            ctx.beginPath()
            ctx.arc(10, 10, 6.8, 0, Math.PI * 2)
            ctx.fill()
        } else if (kind === "taiko") {
            ctx.beginPath()
            ctx.arc(10, 10, 5.5, 0, Math.PI * 2)   // 6.5 outer - stroke/2
            ctx.stroke()
            roundRect(ctx, 10 - 1.35, 10 - 3.75, 2.7, 7.5)
        } else if (kind === "catch") {
            dot(ctx, 8.6, 6.6, 1.7)
            dot(ctx, 12.4, 10, 1.7)
            dot(ctx, 8.6, 13.4, 1.7)
        } else if (kind === "mania") {
            roundRect(ctx, 6.3 - 1, 10 - 3.05, 2, 6.1)
            roundRect(ctx, 10 - 1.35, 10 - 6.45, 2.7, 12.9)
            roundRect(ctx, 13.7 - 1, 10 - 3.05, 2, 6.1)
        }
    }

    function dot(ctx, x, y, r) {
        ctx.beginPath()
        ctx.arc(x, y, r, 0, Math.PI * 2)
        ctx.fill()
    }
    function roundRect(ctx, x, y, w, h) {
        var r = Math.min(w, h) / 2
        ctx.beginPath()
        ctx.moveTo(x + r, y)
        ctx.lineTo(x + w - r, y)
        ctx.arc(x + w - r, y + r, r, -Math.PI / 2, 0)
        ctx.lineTo(x + w, y + h - r)
        ctx.arc(x + w - r, y + h - r, r, 0, Math.PI / 2)
        ctx.lineTo(x + r, y + h)
        ctx.arc(x + r, y + h - r, r, Math.PI / 2, Math.PI)
        ctx.lineTo(x, y + r)
        ctx.arc(x + r, y + r, r, Math.PI, Math.PI * 1.5)
        ctx.closePath()
        ctx.fill()
    }
}
