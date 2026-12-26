import QtQuick
import Quickshell
import Quickshell.Io
import "../Theme/Meow.js" as M
import "../Theme"

// Full network manager for the settings panel (linear, top to bottom):
//   wi-fi      - radio switch, rescan button, network list, inline password field, connect/disconnect
//   bluetooth  - power switch, rescan button, device list, connect / pair+connect / disconnect
// NetworkManager via nmcli, BlueZ via bluetoothctl (Quickshell.Networking/Bluetooth return nothing
// in 0.3.2). Sub-panels can be collapsed; the state is local to this component.
Item {
    id: root
    property var st: null
    property bool wifiOpen: true
    property bool btOpen: true

    width: 334
    implicitHeight: col.implicitHeight
    height: implicitHeight

    property bool wifiOn: false
    property bool btOn: false
    property var wifiList: []          // [{ ssid, signal, sec, inUse }]
    property var known: []             // saved connection names
    property var btDevs: []            // [{ mac, name, connected, paired }]
    property string pendingSsid: ""    // ssid whose password field is open
    property string status: ""
    property string error: ""

    function quote(s) { return "'" + ("" + s).replace(/'/g, "'\\''") + "'" }

    component Cmd: Process {
        id: pr
        property var onText: null
        property var onDone: null
        stdout: StdioCollector {
            onStreamFinished: if (pr.onText) pr.onText(text)
        }
        onExited: function (code, status) { if (pr.onDone) pr.onDone(code, status) }
    }

    function run(cmd, cb) {
        pAct.command = ["sh", "-c", cmd]
        pAct.onDone = function () { if (cb) cb(); refreshSoon.restart() }
        pAct.running = true
    }

    function refreshRadio() {
        pRadio.command = ["sh", "-c", "nmcli radio wifi; bluetoothctl show | grep -E 'Powered|Powered:' | head -1"]
        pRadio.running = true
    }
    function refreshWifi() {
        pWifiList.command = ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list --rescan no 2>/dev/null; echo '##'; nmcli -t -f NAME connection show 2>/dev/null"]
        pWifiList.running = true
    }
    function refreshBt() {
        pBtDevs.command = ["sh", "-c", "bluetoothctl devices | while read -r _ mac rest; do info=$(bluetoothctl info \"$mac\" 2>/dev/null); conn=0; pair=0; echo \"$info\" | grep -q 'Connected: yes' && conn=1; echo \"$info\" | grep -q 'Paired: yes' && pair=1; echo \"$mac|$rest|$conn|$pair\"; done"]
        pBtDevs.running = true
    }
    function refreshAll() { refreshRadio(); refreshWifi(); refreshBt() }

    Cmd {
        id: pRadio
        onText: function (t) {
            var ls = ("" + t).split("\n")
            root.wifiOn = (ls[0] || "").indexOf("enabled") >= 0
            root.btOn = (ls[1] || "").indexOf("Powered: yes") >= 0
        }
    }
    Cmd {
        id: pWifiList
        onText: function (t) {
            var parts = ("" + t).split("##")
            var out = []
            var ls = parts[0].split("\n")
            for (var i = 0; i < ls.length; i++) {
                var l = ls[i]
                if (l.indexOf(":") < 0) continue
                l = l.replace(/\\:/g, "\u0001")
                var f = l.split(":")
                if (f.length < 4) continue
                var ssid = f[1].replace(/\u0001/g, ":")
                if (ssid === "") continue
                out.push({ ssid: ssid, signal: parseInt(f[2]) || 0, sec: f[3], inUse: f[0].indexOf("*") >= 0 })
            }
            // dedupe by ssid, keep strongest; sort connected first then signal
            var best = {}
            for (var j = 0; j < out.length; j++) {
                var n = out[j]
                var old = best[n.ssid]
                if (!old || n.signal > old.signal || n.inUse) best[n.ssid] = n
            }
            var res = []
            for (var k in best) res.push(best[k])
            res.sort(function (a, b) { if (a.inUse !== b.inUse) return a.inUse ? -1 : 1; return b.signal - a.signal })
            root.wifiList = res
            root.known = (parts[1] || "").split("\n").map(function (x) { return x.trim() }).filter(function (x) { return x !== "" })
        }
    }
    Cmd {
        id: pBtDevs
        onText: function (t) {
            var out = []
            var ls = ("" + t).split("\n")
            for (var i = 0; i < ls.length; i++) {
                var f = ls[i].split("|")
                if (f.length < 4) continue
                out.push({ mac: f[0], name: f[1] || f[0], connected: f[2] === "1", paired: f[3] === "1" })
            }
            out.sort(function (a, b) { if (a.connected !== b.connected) return a.connected ? -1 : 1; return a.name.localeCompare(b.name) })
            root.btDevs = out
        }
    }
    Cmd { id: pAct }

    Timer { id: refreshSoon; interval: 1200; onTriggered: root.refreshAll() }
    Timer { interval: 8000; repeat: true; running: root.visible; onTriggered: if (!pWifiList.running && !pAct.running) root.refreshAll() }
    Component.onCompleted: refreshAll()
    onVisibleChanged: if (!visible) cancelPsk()

    // ---- actions ----
    function toggleWifi() {
        root.status = ""
        run("nmcli radio wifi " + (root.wifiOn ? "off" : "on"))
    }
    function toggleBt() {
        root.status = ""
        run("bluetoothctl power " + (root.btOn ? "off" : "on"))
    }
    function rescanWifi() {
        root.status = "scanning wi-fi..."
        pAct.command = ["sh", "-c", "nmcli device wifi rescan 2>&1; sleep 2"]
        pAct.onDone = function () { root.status = ""; root.refreshAll() }
        pAct.running = true
    }
    function rescanBt() {
        root.status = "scanning bluetooth (6 s)..."
        pAct.command = ["sh", "-c", "bluetoothctl --timeout 6 scan on >/dev/null 2>&1"]
        pAct.onDone = function () { root.status = ""; root.refreshAll() }
        pAct.running = true
    }
    function connectWifi(n) {
        if (n.inUse) { run("nmcli connection down id " + quote(n.ssid)); return }
        var saved = root.known.indexOf(n.ssid) >= 0
        if (saved || n.sec === "") { run("nmcli device wifi connect " + quote(n.ssid)); return }
        root.pendingSsid = n.ssid
        pskInput.text = ""
        if (root.st) root.st.textFocus = true
        Qt.callLater(function () { pskInput.forceActiveFocus() })
    }
    function submitPsk() {
        var ssid = root.pendingSsid
        if (ssid === "") return
        var psk = pskInput.text
        root.pendingSsid = ""
        if (root.st) root.st.textFocus = false
        pskInput.text = ""
        if (psk !== "") run("nmcli device wifi connect " + quote(ssid) + " password " + quote(psk))
    }
    function cancelPsk() {
        root.pendingSsid = ""
        if (root.st) root.st.textFocus = false
        pskInput.text = ""
    }
    function btAction(d) {
        root.status = ""
        if (d.connected) run("bluetoothctl disconnect " + d.mac)
        else if (d.paired) run("bluetoothctl connect " + d.mac)
        else run("sh -c 'bluetoothctl pair " + d.mac + "; bluetoothctl connect " + d.mac + "'")
    }

    component Sw: Item {
        id: sw
        property bool checked: false
        signal toggled()
        width: 38; height: 22
        Rectangle {
            anchors.fill: parent
            radius: 11
            color: sw.checked ? MeowColors.accentFill : MeowColors.surface2
            border.width: 1
            border.color: sw.checked ? MeowColors.accent : MeowColors.border
            Behavior on color { ColorAnimation { duration: 160 } }
            Rectangle {
                width: 16; height: 16; radius: 8
                y: 3
                x: sw.checked ? parent.width - 19 : 3
                color: sw.checked ? MeowColors.onFill : MeowColors.text
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sw.toggled() }
    }
    component Btn: Rectangle {
        id: b
        property string label: ""
        signal clicked()
        width: bt.implicitWidth + 22
        height: 26
        radius: M.radiusXs
        color: bma.containsMouse ? MeowColors.surface2 : MeowColors.surface
        border.width: 1
        border.color: bma.containsMouse ? MeowColors.accent : MeowColors.border
        Behavior on border.color { ColorAnimation { duration: 140 } }
        Text {
            id: bt
            anchors.centerIn: parent
            text: b.label
            color: bma.containsMouse ? MeowColors.accent : MeowColors.text
            font.family: M.fontMono
            font.pixelSize: 10
        }
        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
    }
    component Head: Item {
        id: hd
        property string label: ""
        property bool open: true
        property bool on: false
        signal toggled()
        height: 34
        width: parent ? parent.width : 334
        Text {
            x: 2
            anchors.verticalCenter: parent.verticalCenter
            text: hd.label
            color: MeowColors.text
            font.family: M.fontSans
            font.pixelSize: 14
            font.weight: Font.Medium
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Sw { checked: hd.on; onToggled: hd.toggled() }
        }
        MouseArea {
            anchors.fill: parent
            anchors.rightMargin: 48
            cursorShape: Qt.PointingHandCursor
            onClicked: hd.open = !hd.open
        }
    }

    Column {
        id: col
        width: parent.width
        spacing: 8

        // ================= wi-fi =================
        Head {
            label: "wi-fi"
            open: root.wifiOpen
            on: root.wifiOn
            onToggled: root.toggleWifi()
            onOpenChanged: root.wifiOpen = open
        }
        Item {
            visible: root.wifiOpen
            width: parent.width
            height: root.wifiOpen ? wifiCol.height : 0
            clip: true
            Column {
                id: wifiCol
                width: parent.width
                spacing: 4
                Row {
                    spacing: 8
                    Btn { label: "\u21bb rescan"; onClicked: root.rescanWifi() }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.status
                        color: MeowColors.muted
                        font.family: M.fontMono
                        font.pixelSize: 10
                    }
                }
                Text {
                    visible: root.wifiList.length === 0
                    text: root.wifiOn ? "no networks found" : "wi-fi is off"
                    color: MeowColors.muted
                    font.family: M.fontMono
                    font.pixelSize: 10
                }
                Repeater {
                    model: root.wifiList
                    delegate: Column {
                        id: netCol
                        required property var modelData
                        required property int index
                        width: wifiCol.width
                        spacing: 4
                        Rectangle {
                            width: parent.width
                            height: 38
                            radius: M.radiusXs
                            color: nMa.containsMouse ? MeowColors.surface2 : MeowColors.surface
                            border.width: 1
                            border.color: netCol.modelData.inUse ? MeowColors.accent : MeowColors.border
                            Behavior on color { ColorAnimation { duration: 140 } }
                            Text {
                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: netCol.modelData.inUse ? "\uf1eb" : "\uf023"
                                visible: netCol.modelData.inUse || netCol.modelData.sec !== ""
                                color: netCol.modelData.inUse ? MeowColors.accent : MeowColors.muted
                                font.family: "Symbols Nerd Font"
                                font.pixelSize: 12
                            }
                            Text {
                                x: 30
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 90
                                text: netCol.modelData.ssid
                                color: netCol.modelData.inUse ? MeowColors.accent : MeowColors.text
                                elide: Text.ElideRight
                                font.family: M.fontSans
                                font.pixelSize: 13
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: netCol.modelData.inUse ? "connected" : (netCol.modelData.signal + "%")
                                color: netCol.modelData.inUse ? MeowColors.accent : MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 10
                            }
                            MouseArea {
                                id: nMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.connectWifi(netCol.modelData)
                            }
                        }
                    }
                }
                Rectangle {
                    visible: root.pendingSsid !== ""
                    width: parent.width
                    height: visible ? 36 : 0
                    radius: M.radiusXs
                    color: MeowColors.bg
                    border.width: 1
                    border.color: MeowColors.accent
                    TextInput {
                        id: pskInput
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 96
                        color: MeowColors.text
                        font.family: M.fontMono
                        font.pixelSize: 12
                        echoMode: TextInput.Password
                        selectionColor: M.a(MeowColors.accentFill, 0.5)
                        clip: true
                        Keys.onReturnPressed: root.submitPsk()
                        Keys.onEnterPressed: root.submitPsk()
                        Keys.onEscapePressed: root.cancelPsk()
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pskInput.text === ""
                        text: "password of " + root.pendingSsid
                        color: MeowColors.muted
                        font.family: M.fontMono
                        font.pixelSize: 11
                    }
                    Btn {
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        label: "connect"
                        onClicked: root.submitPsk()
                    }
                }
            }
        }

        // ================= bluetooth =================
        Rectangle { width: parent.width; height: 1; color: MeowColors.border; opacity: 0.5 }
        Head {
            label: "bluetooth"
            open: root.btOpen
            on: root.btOn
            onToggled: root.toggleBt()
            onOpenChanged: root.btOpen = open
        }
        Item {
            visible: root.btOpen
            width: parent.width
            height: root.btOpen ? btCol.height : 0
            clip: true
            Column {
                id: btCol
                width: parent.width
                spacing: 4
                Row {
                    spacing: 8
                    Btn { label: "\u21bb rescan"; onClicked: root.rescanBt() }
                }
                Text {
                    visible: root.btDevs.length === 0
                    text: root.btOn ? "no devices known" : "bluetooth is off"
                    color: MeowColors.muted
                    font.family: M.fontMono
                    font.pixelSize: 10
                }
                Repeater {
                    model: root.btDevs
                    delegate: Rectangle {
                        id: btRow
                        required property var modelData
                        width: btCol.width
                        height: 36
                        radius: M.radiusXs
                        color: bMa.containsMouse ? MeowColors.surface2 : MeowColors.surface
                        border.width: 1
                        border.color: btRow.modelData.connected ? MeowColors.accent : MeowColors.border
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Text {
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: btRow.modelData.connected ? "\uf293" : "\uf294"
                            color: btRow.modelData.connected ? MeowColors.accent : MeowColors.muted
                            font.family: "Symbols Nerd Font"
                            font.pixelSize: 12
                        }
                        Text {
                            x: 30
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 100
                            text: btRow.modelData.name
                            color: btRow.modelData.connected ? MeowColors.accent : MeowColors.text
                            elide: Text.ElideRight
                            font.family: M.fontSans
                            font.pixelSize: 13
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: btRow.modelData.connected ? "connected" : (btRow.modelData.paired ? "paired" : "new")
                            color: MeowColors.muted
                            font.family: M.fontMono
                            font.pixelSize: 10
                        }
                        MouseArea {
                            id: bMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.btAction(btRow.modelData)
                        }
                    }
                }
            }
        }
    }
}
