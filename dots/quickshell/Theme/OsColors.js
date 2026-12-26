.pragma library
// Fixed osu! UI colours, straight from the sources:
//   osu.Game/Graphics/OsuColour.cs  — Gray(amt) = new Color4(amt, amt, amt, 1), Gray0..GrayF = #000..#fff
//   osu.Game/Overlays/Toolbar/*     — toolbar / selector / hover / flash / ruleset colours

// Toolbar.cs: ToolbarBackground / left / right containers -> OsuColour.Gray(0.1f)
var toolbarBg = "#191919"
// Toolbar.cs ToolbarRulesetSelector -> OpaqueBackground (Box Gray(30)) + Triangles Gray(40) / Gray(20)
var selectorBg = "#1e1e1e"
var trianglesLight = "#282828"
var trianglesDark = "#141414"
// ToolbarRulesetTabButton: Active icon colour FromHex("#00FFAA"), idle colours.GrayF
var activeRuleset = "#00ffaa"
var idleIcon = "#ffffff"
// AnalogClockDisplay: second hand + centre dot use colours.PinkLight
var pinkLight = "#ff99cc"
// ToolbarNotificationButton CountCircle: Color4.Red
var badgeRed = "#ff0000"
// OsuButton hover fallback (colours.Yellow) — kept for other components
var yellow = "#ffcc22"

// Additive overlays approximated as white alpha over the toolbar background:
//   HoverBackground = OsuColour.Gray(80).Opacity(180) additive -> adds ~56 over #191919
//   flashBackground = White.Opacity(100) additive -> adds ~100
//   alpha = added / (255 - 25)
var hoverWhite = 0.245
var flashWhite = 0.435

// Gray(amt) helper for anything else: 0..1 -> "#rrggbb"
function gray(v) {
    var c = Math.round(Math.max(0, Math.min(1, v)) * 255)
    var h = c.toString(16)
    if (h.length < 2) h = "0" + h
    return "#" + h + h + h
}
// Gray(byte) helper: 0..255
function grayByte(b) { return gray(b / 255) }
