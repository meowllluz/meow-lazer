.pragma library
// Meow Linux design tokens - taken from DESIGN.md in the distro repo (the site's rizo palette:
// two inks on paper; dark theme = the paper became ink and the pink glows on it).
// No gradients, no glass, only flat planes, hairline borders, big type and one pink accent.

var bg = "#14110F"           // --bg        dark ink (page / panels)
var surface = "#1D1916"      // --surface   cards, rows
var surface2 = "#27211D"     // --surface-2 nested level, plates, icon tiles
var border = "#3A322B"       // --border    hairline lines
var text = "#F2EADB"         // --text      main text
var muted = "#B5A897"        // --muted     secondary text
var accent = "#FF6B93"       // --accent    accent text, links
var accentFill = "#FF5C8A"   // --accent-fill pink fill (buttons, icon tiles)
var onFill = "#171310"       // text / icons on top of accentFill
var word = "#221C17"         // giant background wordmark

// Typography: Google Sans for display/UI, Google Sans Code for code, numbers, tags, labels
var fontSans = "Google Sans"
var fontMono = "Google Sans Code"

// Radii: 28 big cards, 16 rows / row-buttons, 12 buttons / icon tiles / chips, 8 tooltips
var radiusL = 28
var radiusM = 16
var radiusS = 12
var radiusXs = 8

// Cubic bezier solver for the site's easing tokens (CSS cubic-bezier(x1, y1, x2, y2)).
function bezier(x1, y1, x2, y2) {
    function sample(a, b, t) {
        return ((1 - 3 * b + 3 * a) * t + (3 * b - 6 * a)) * t * t + 3 * a * t
    }
    return function (t) {
        if (t <= 0) return 0
        if (t >= 1) return 1
        var lo = 0, hi = 1, s = t
        for (var i = 0; i < 14; i++) {
            s = (lo + hi) / 2
            if (sample(x1, x2, s) < t) lo = s
            else hi = s
        }
        return sample(y1, y2, s)
    }
}

// --ease-std    hover / presses
var easeStd = bezier(0.2, 0, 0, 1)
// --ease-emph   appearances, expanding panels
var easeEmph = bezier(0.05, 0.7, 0.1, 1)
// --ease-spring only button lift / plus bounce
var easeSpring = bezier(0.34, 1.4, 0.64, 1)
// --ease-in     roll / accelerated start
var easeIn = bezier(0.62, 0, 0.9, 0.22)

// "#rrggbb" + alpha (0..1) -> "#aarrggbb". Accepts a hex string or a QML color object
// (MeowColors.* are reactive color properties, so callers pass objects).
function a(col, alpha) {
    var al = Math.round(Math.max(0, Math.min(1, alpha)) * 255)
    var h = al.toString(16)
    if (h.length < 2) h = "0" + h
    var hex
    if (typeof col === "string") {
        hex = col
    } else {
        function ch(v) {
            var s = Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16)
            return s.length < 2 ? "0" + s : s
        }
        hex = "#" + ch(col.r) + ch(col.g) + ch(col.b)
    }
    return "#" + h + hex.slice(1)
}
