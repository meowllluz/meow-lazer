import QtQuick
import "../Theme/OsColors.js" as Os

// Animated osu.Game/Graphics/Backgrounds/Triangles.cs (used by OpaqueBackground in the
// ToolbarRulesetSelector):
//   triangle_size = 100, equilateral ratio 0.866, base_velocity = 50, Velocity = 1
//   AimCount = width * height * 0.002 * SpawnRatio (SpawnRatio = 1)
//   particle scale ~ normal(mean 0.5, std dev 0.16), clamped >= 0.1
//   colour = lerp(ColourDark, ColourLight, random shade)
//   every frame: newY = Y + max(0.5, scale) * (-elapsed * Velocity * 50 / height)
//   respawn at a random X on the bottom edge once the triangle's bottom passes the top.
Canvas {
    id: canvas
    property real velocity: 1
    property color colourLight: Os.trianglesLight
    property color colourDark: Os.trianglesDark
    property color baseColour: Os.selectorBg

    property var particles: []
    property real lastT: 0

    function init() {
        var count = Math.max(1, Math.floor(width * height * 0.002))
        var arr = []
        for (var i = 0; i < count; i++) arr.push(newParticle(true))
        particles = arr
        lastT = Date.now()
        requestPaint()
    }
    function newParticle(randomY) {
        var u1 = 1 - Math.random()
        var u2 = 1 - Math.random()
        var z = Math.sqrt(-2 * Math.log(u1)) * Math.sin(2 * Math.PI * u2)
        var scale = Math.max(0.5 + 0.16 * z, 0.1)
        var maxOffset = 100 * scale * 0.866 / height      // triangle apex may start above the top
        var y = randomY ? (-maxOffset + Math.random() * (1 + maxOffset)) : 1
        return { x: Math.random(), y: y, scale: scale, shade: Math.random() }
    }
    function shadeColour(t) {
        // lerp(ColourDark, ColourLight, t); colour props are QColor -> "#rrggbb"
        var ds = String(colourDark), ls = String(colourLight)
        var dr = parseInt(ds.slice(1, 3), 16), dg = parseInt(ds.slice(3, 5), 16), db = parseInt(ds.slice(5, 7), 16)
        var lr = parseInt(ls.slice(1, 3), 16), lg = parseInt(ls.slice(3, 5), 16), lb = parseInt(ls.slice(5, 7), 16)
        return "rgb(" + Math.round(dr + (lr - dr) * t) + "," + Math.round(dg + (lg - dg) * t) + "," + Math.round(db + (lb - db) * t) + ")"
    }
    function step() {
        var now = Date.now()
        var dt = Math.min(0.05, (now - lastT) / 1000)
        lastT = now
        if (dt <= 0 || height <= 0) return
        var moved = -dt * velocity * 50 / height         // relative Y units per frame
        for (var i = 0; i < particles.length; i++) {
            var p = particles[i]
            var newY = p.y + Math.max(0.5, p.scale) * moved
            var bottomY = newY + 100 * p.scale * 0.866 / height
            if (bottomY < 0) {
                var q = newParticle(false)
                p.x = q.x
                p.y = q.y
            } else {
                p.y = newY
            }
        }
        requestPaint()
    }
    onWidthChanged: if (width > 0 && height > 0) init()
    onHeightChanged: if (width > 0 && height > 0) init()
    Component.onCompleted: if (width > 0 && height > 0) init()
    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        ctx.fillStyle = baseColour
        ctx.fillRect(0, 0, width, height)
        for (var i = 0; i < particles.length; i++) {
            var p = particles[i]
            var w = 100 * p.scale
            var h = w * 0.866
            var x = p.x * width
            var y = p.y * height
            ctx.fillStyle = shadeColour(p.shade)
            ctx.beginPath()
            ctx.moveTo(x, y)
            ctx.lineTo(x + w / 2, y + h)
            ctx.lineTo(x - w / 2, y + h)
            ctx.closePath()
            ctx.fill()
        }
    }

    Timer {
        interval: 16
        running: canvas.visible
        repeat: true
        onTriggered: canvas.step()
    }
}
