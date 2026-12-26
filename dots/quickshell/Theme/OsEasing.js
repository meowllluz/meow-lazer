.pragma library
// osu!lazer easing curves — ported 1:1 from osu-framework
// osu.Framework/Graphics/Transforms/DefaultEasingFunction.cs
// (the old Easing.cs no longer exists). Do not "improve" the formulas:
// the expo/elastic offset terms are what make the curves start at 0 and end at 1.

var expoOffset = Math.pow(2, -10)
var elasticConst = 2 * Math.PI / 0.3
var elasticConst2 = 0.3 / 4
var elasticOffsetFull = Math.pow(2, -11)
var elasticOffsetHalf = Math.pow(2, -10) * Math.sin((0.5 - elasticConst2) * elasticConst)
var elasticOffsetQuarter = Math.pow(2, -10) * Math.sin((0.25 - elasticConst2) * elasticConst)
var backConst = 1.70158
var backConst2 = backConst * 1.525
var bounceConst = 1 / 2.75

function linear(t) { return t }
function inQuad(t) { return t * t }
function outQuad(t) { return t * (2 - t) }
function out(t) { return outQuad(t) }
function in_(t) { return inQuad(t) }
function inOutQuad(t) {
    if (t < 0.5) return t * t * 2
    var p = t - 1
    return p * p * -2 + 1
}
function inCubic(t) { return t * t * t }
function outCubic(t) { var p = t - 1; return p * p * p + 1 }
function inOutCubic(t) {
    if (t < 0.5) return t * t * t * 4
    var p = t - 1
    return p * p * p * 4 + 1
}
function inQuart(t) { return t * t * t * t }
function outQuart(t) { var p = t - 1; return 1 - p * p * p * p }
function inOutQuart(t) {
    if (t < 0.5) return 8 * t * t * t * t
    var p = t - 1
    return 1 - 8 * p * p * p * p
}
function inQuint(t) { return t * t * t * t * t }
function outQuint(t) { var p = t - 1; return p * p * p * p * p + 1 }
function inExpo(t) { return Math.pow(2, 10 * (t - 1)) + expoOffset * (t - 1) }
function outExpo(t) { return -Math.pow(2, -10 * t) + 1 + expoOffset * t }
function inSine(t) { return 1 - Math.cos(t * Math.PI / 2) }
function outSine(t) { return Math.sin(t * Math.PI / 2) }
function inOutSine(t) { return -(Math.cos(Math.PI * t) - 1) / 2 }
function inBack(t) { return t * t * ((backConst + 1) * t - backConst) }
function outBack(t) {
    var p = t - 1
    return p * p * ((backConst + 1) * p + backConst) + 1
}
function inOutBack(t) {
    if (t < 0.5) return 0.5 * t * t * ((backConst2 + 1) * t - backConst2)
    var p = t - 2
    return 0.5 * (p * p * ((backConst2 + 1) * p + backConst2) + 2)
}
function outBounce(t) {
    if (t < bounceConst) return 7.5625 * t * t
    if (t < 2 * bounceConst) { t -= 1.5 * bounceConst; return 7.5625 * t * t + 0.75 }
    if (t < 2.5 * bounceConst) { t -= 2.25 * bounceConst; return 7.5625 * t * t + 0.9375 }
    t -= 2.625 * bounceConst
    return 7.5625 * t * t + 0.984375
}
function outElastic(t) {
    return Math.pow(2, -10 * t) * Math.sin((t - elasticConst2) * elasticConst) + 1 - elasticOffsetFull * t
}
function outElasticHalf(t) {
    return Math.pow(2, -10 * t) * Math.sin((0.5 * t - elasticConst2) * elasticConst) + 1 - elasticOffsetHalf * t
}
function outElasticQuarter(t) {
    return Math.pow(2, -10 * t) * Math.sin((0.25 * t - elasticConst2) * elasticConst) + 1 - elasticOffsetQuarter * t
}
function inOutElastic(t) {
    var inOutElasticOffset = Math.pow(2, -10) * Math.sin((1 - elasticConst2 * 1.5) * elasticConst / 1.5)
    t = t * 2
    if (t < 1) {
        return -0.5 * (Math.pow(2, -10 + 10 * t) * Math.sin((1 - elasticConst2 * 1.5 - t) * elasticConst / 1.5) - inOutElasticOffset * (1 - t))
    }
    t = t - 1
    return 0.5 * (Math.pow(2, -10 * t) * Math.sin((t - elasticConst2 * 1.5) * elasticConst / 1.5) - inOutElasticOffset * t) + 1
}
