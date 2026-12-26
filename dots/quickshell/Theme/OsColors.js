.pragma library
// Fixed osu! UI colours, straight from the sources:
//   osu.Game/Graphics/OsuColour.cs  — Gray(amt) = new Color4(amt, amt, amt, 1), Gray0..GrayF = #000..#fff
//   osu.Game/Overlays/Toolbar/*     — toolbar / selector / hover / flash / ruleset colours
//   osu.Game/Overlays/OverlayColourProvider.cs — overlay drawer palette (Purple scheme, hue 255)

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
// OsuColour: Yellow / YellowDark / YellowDarker
var yellow = "#ffcc22"
var yellowDark = "#eeaa00"
var yellowDarker = "#cc6600"

// Additive overlays approximated as white alpha over the toolbar background:
//   HoverBackground = OsuColour.Gray(80).Opacity(180) additive -> adds ~56 over #191919
//   flashBackground = White.Opacity(100) additive -> adds ~100
//   alpha = added / (255 - 25)
var hoverWhite = 0.245
var flashWhite = 0.435
// ToolbarOverlayToggleButton stateBackground: colours.Carmine (#ff0542).Opacity(180) additive
// Carmine adds (180, 3.5, 46.6) over #191919 -> #cd1d48 (FadeIn/FadeOut 200 OutQuint)
var carmine = "#ff0542"
var carmineAdd = "#cd1d48"

// OverlayColourProvider(OverlayColourScheme.Purple): HSL(255/360, saturation, lightness)
var ovBg3 = "#3d3946"         // Background3  getColour(0.1, 0.25)
var ovBg4 = "#302e38"         // Background4  getColour(0.1, 0.20) — settings content
var ovBg5 = "#24222a"         // Background5  getColour(0.1, 0.15) — settings sidebar
var ovLight1 = "#c2b8e0"      // Light1       getColour(0.4, 0.80)
var ovLight3 = "#a394d1"      // Light3       getColour(0.4, 0.70)
var ovForeground1 = "#948fa3" // Foreground1  getColour(0.1, 0.60)
var ovColour3 = "#5933cc"     // Colour3      getColour(0.6, 0.50)
var ovHighlight1 = "#8c66ff"  // Highlight1   getColour(1.0, 0.70)

// Gray(amt) helper for anything else: 0..1 -> "#rrggbb"
function gray(v) {
    var c = Math.round(Math.max(0, Math.min(1, v)) * 255)
    var h = c.toString(16)
    if (h.length < 2) h = "0" + h
    return "#" + h + h + h
}
// Gray(byte) helper: 0..255
function grayByte(b) { return gray(b / 255) }
// "#rrggbb" + alpha (0..1) -> "#aarrggbb"
function a(col, alpha) {
    var al = Math.round(Math.max(0, Math.min(1, alpha)) * 255)
    var h = al.toString(16)
    if (h.length < 2) h = "0" + h
    return "#" + h + col.slice(1)
}

// OsuColour.cs — VolumeOverlay meters
var pinkDarker = "#bb1177";   // MasterVolumeMeter -> PinkDarker
var blueDarker = "#2299bb";   // Music/Effect/HitsoundVolume -> BlueDarker
var pinkLight  = "#ff66ab";   // MuteButton hover border (PinkLight)
var gray1      = "#111111";   // colours.Gray1 (meter background, label pill, mute button)
var green = "#88b300";        // OsuColour.Green (SimpleNotification light)
