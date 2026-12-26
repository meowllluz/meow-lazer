import QtQuick
import "../Theme/OsEasing.js" as E

// Mimics osu-framework's *.To(value, duration, easing) transforms with the exact
// osu easing curves (Qt's Easing.* enums differ for Expo/Elastic).
//   scaleAnim.run(1.1, 500, E.outElastic)
QtObject {
    id: root
    property real from: 0
    property real to: 0
    property real duration: 300
    property var curve: E.outQuint
    property real progress: 0
    readonly property real value: from + (to - from) * (curve ? curve(Math.max(0, Math.min(1, progress))) : progress)
    readonly property bool running: anim.running
    signal finished()

    function run(target, ms, easing) {
        if (ms !== undefined && ms !== null) duration = ms
        if (easing !== undefined && easing !== null) curve = easing
        stop()
        from = value
        to = target
        progress = 0
        anim.start()
    }
    function jump(v) { stop(); from = v; to = v; progress = 0 }
    function stop() { anim.stop() }

    property NumberAnimation anim: NumberAnimation {
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: root.duration
        easing.type: Easing.Linear
        onFinished: root.finished()
    }
}
