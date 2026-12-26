.pragma library
// Style constants lifted from osu!lazer sources (see osu.Game/Graphics, Overlays/Toolbar).

// OsuLogo / Toolbar.HEIGHT = 40, ToolbarButton 40x40, icon 20
var barHeight = 40
var iconSize = 20
var buttonHeight = 40

// UI scale: in game the 40 px toolbar renders 59 px tall on a 2560x1440 display
// (osu! UI scale ~1.475). The bar is laid out in the 40 px coordinate space and
// scaled by this factor so it matches the game 1:1.
var uiScale = 1.475
var barPx = Math.round(barHeight * uiScale)

// CornerRadius: OsuButton / OsuTextBox = 5, ToolbarButton = 6, OsuAnimatedButton = 10
var radius = 5
var radiusToolbar = 6
var radiusCard = 10
var radiusField = 5

// osu! Fonts: Torus / Torus-Alternate (not redistributable - default is Google Sans, changeable in settings)
var defaultFont = "Google Sans"
var iconFamily = "Symbols Nerd Font"
var primaryAltFont = "Google Sans Display"

// Type scale (OsuFont.cs style presets)
var fontSizeBody = 16
var fontSizeCaption = 14
var fontSizeHeading2 = 18
var fontSizeHeading1 = 22
var fontSizeTitle = 32

// Animation durations used across osu.Game (ms)
var durHoverIn = 300
var durHoverOut = 200
var durHoverButton = 500
var durFlash = 800
var durFadeIn = 200
var durFadeOut = 100
var durPopIn = 800
var durPopOut = 500
