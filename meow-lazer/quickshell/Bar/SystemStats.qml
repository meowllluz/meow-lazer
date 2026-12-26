import QtQuick
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme"

// System counters in the bar: RAM, CPU load, GPU temperature, VRAM load and the battery
// (only shown when a battery exists, i.e. on laptops). Values come from scripts/sysinfo.py
// via State.sysInfo once per second. Line-art strip: mono labels in mute, values in ink.
Row {
    id: root
    property var st: null
    spacing: 0
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    readonly property var items: {
        if (!st) return []
        var out = []
        out.push({ k: "ram", v: st.ramUsed.toFixed(1) + "/" + Math.round(st.ramTotal) + "g" })
        out.push({ k: "cpu", v: st.cpuPct + "%" })
        out.push({ k: "gpu", v: st.gpuTemp + "\u00b0" })
        out.push({ k: "vram", v: (st.vramUsed / 1024).toFixed(1) + "/" + Math.round(st.vramTotal / 1024) + "g" })
        if (st.batStatus !== "-") out.push({ k: "bat", v: st.batPct + "%" + (st.batStatus === "chg" ? " \u26a1" : "") })
        return out
    }

    Repeater {
        model: root.items
        delegate: Row {
            required property var modelData
            required property int index
            spacing: 0
            height: 20

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.RichText
                text: "<font color='" + MeowColors.muted + "'>" + modelData.k + "</font> " + modelData.v
                color: MeowColors.text
                font.family: M.fontMono
                font.pixelSize: 11
            }
            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: 15
                height: 12
                Rectangle {
                    anchors.centerIn: parent
                    width: 1
                    height: 12
                    color: MeowColors.border
                    visible: index < root.items.length - 1
                }
            }
        }
    }
    Item { width: 6; height: 1 }
}
