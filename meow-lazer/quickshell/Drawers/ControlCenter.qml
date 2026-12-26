import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../Theme/Tokens.js" as T
import "../Theme/Meow.js" as M
import "../Theme/OsEasing.js" as E
import "../Components"
import "../Theme"

// Control center - the footer of the notifications drawer (Meow Linux design: flat plates,
// hairline borders, mono labels, pink accent + soft glow on hover like .req-card:hover).
//   4 tiles in a 2x2 grid:
//     power      -> expands into lock / power off / sleep / reboot
//     power mode -> cycles the power profile (power-profiles-daemon via UPower.PowerProfiles)
//     network    -> expands into wi-fi (switch + networks, NetworkManager via nmcli) and
//                   bluetooth (switch + paired devices, BlueZ via bluetoothctl)
//     quiet      -> mute: notifications skip the toast and go straight to the list (DND)
Item {
    id: cc
    property var st: null
    readonly property string panel: st ? st.ccPanel : ""
    // max total height the drawer can give us (set by NotificationsDrawer) - long lists scroll
    property real maxHeight: 0
    readonly property real fixedHeight: 16 + 8 + 162 + 8      // label + spacings + tile grid
    readonly property real netMaxHeight: Math.max(120, maxHeight - fixedHeight)
    implicitHeight: body.implicitHeight
    height: implicitHeight

    // ---- state fed by the nmcli / bluetoothctl helpers ---------------------------------
    property bool wifiOn: false
    property var wifiNets: []         // [{ ssid, signal, security, inUse }]
    property var knownNets: ({})      // ssid -> true (saved connection profile)
    property bool btOn: false
    property var btDevs: []           // [{ mac, name }]
    property string pendingSsid: ""

    function quote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

    // ---- one-shot command helper (separate Process per stream kind) ---------------------
    component Sh: Process {
        id: shp
        property var cb: null
        stdout: StdioCollector {
            onStreamFinished: {
                var f = shp.cb
                shp.cb = null
                if (f) f(text)
            }
        }
        function runCmd(cmd, callback) {
            cb = callback
            command = ["sh", "-c", cmd]
            running = true
        }
    }

    Sh {
        id: pWifiRadio
        onExited: cc.refreshWifiList()
    }
    Sh {
        id: pWifiList
        function run(cmd, callback) { runCmd(cmd, callback) }
        onExited: if (cc.panel === "net") cc.refreshKnown()
    }
    Sh {
        id: pKnown
        function run(cmd, callback) { runCmd(cmd, callback) }
    }
    Sh {
        id: pBtShow
        function run(cmd, callback) { runCmd(cmd, callback) }
    }
    Sh {
        id: pBtDevs
        function run(cmd, callback) { runCmd(cmd, callback) }
    }
    Sh {
        id: pAct
        onExited: cc.refreshSoon.restart()
    }

    function refreshWifiRadio() {
        pWifiRadio.runCmd("nmcli radio wifi", function (t) { cc.wifiOn = t.trim() === "enabled" })
    }
    function refreshWifiList() {
        pWifiList.runCmd("nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list --rescan no", function (t) {
            cc.wifiNets = cc.parseWifi(t)
        })
    }
    function refreshKnown() {
        pKnown.runCmd("nmcli -t -f NAME connection show", function (t) {
            var map = ({})
            var ls = t.split("\n")
            for (var i = 0; i < ls.length; i++) if (ls[i].trim() !== "") map[ls[i]] = true
            cc.knownNets = map
        })
    }
    function parseWifi(text) {
        var out = []
        var seen = ({})
        var ls = String(text).split("\n")
        for (var i = 0; i < ls.length; i++) {
            var l = ls[i]
            if (l.trim() === "") continue
            // nmcli escapes ':' as '\:' -> swap it out before splitting
            var parts = l.replace(/\\:/g, "\u0001").split(":")
            if (parts.length < 4) continue
            var ssid = parts[1].replace(/\u0001/g, ":")
            if (ssid === "") continue
            var rec = {
                ssid: ssid,
                signal: parseInt(parts[2], 10) || 0,
                security: parts[3].replace(/\u0001/g, ":"),
                inUse: parts[0].trim() === "*"
            }
            if (seen[ssid]) {
                if (rec.inUse || rec.signal > seen[ssid].signal) seen[ssid].signal = rec.signal
                if (rec.inUse) seen[ssid].inUse = true
                continue
            }
            seen[ssid] = rec
            out.push(rec)
        }
        out.sort(function (a, b) {
            if (a.inUse !== b.inUse) return a.inUse ? -1 : 1
            return b.signal - a.signal
        })
        return out
    }
    function refreshBt() {
        pBtShow.runCmd("bluetoothctl show", function (t) {
            cc.btOn = /Powered:\s+yes/.test(t)
            if (cc.btOn) cc.refreshBtDevs()
            else cc.btDevs = []
        })
    }
    function refreshBtDevs() {
        pBtDevs.runCmd("bluetoothctl devices", function (t) {
            var out = []
            var ls = t.split("\n")
            for (var i = 0; i < ls.length; i++) {
                var m = ls[i].match(/^Device\s+([0-9A-F:]{17})\s+(.*)$/)
                if (m) out.push({ mac: m[1], name: m[2] || m[1] })
            }
            cc.btDevs = out
        })
    }
    function refreshAll() {
        refreshWifiRadio()
        refreshKnown()
        refreshBt()
    }
    Timer { id: refreshSoon; interval: 900; onTriggered: cc.refreshAll() }
    Timer { id: refreshLoop; interval: 5000; repeat: true; running: cc.panel === "net"; onTriggered: cc.refreshAll() }

    // ---- actions -------------------------------------------------------------------------
    function run(cmd) { Quickshell.execDetached(cmd) }
    function powerAction(name) {
        if (cc.st) cc.st.ccPanel = ""
        if (name === "lock") run(["loginctl", "lock-session"])
        else if (name === "poweroff") run(["systemctl", "poweroff"])
        else if (name === "suspend") run(["systemctl", "suspend"])
        else if (name === "reboot") run(["systemctl", "reboot"])
    }
    function toggleWifi() {
        cc.wifiOn = !cc.wifiOn
        pAct.runCmd("nmcli radio wifi " + (cc.wifiOn ? "on" : "off"), function () {})
    }
    function toggleBt() {
        cc.btOn = !cc.btOn
        pAct.runCmd("bluetoothctl power " + (cc.btOn ? "on" : "off"), function () {})
    }
    function clickNetwork(n) {
        if (n.inUse) {
            pAct.runCmd("nmcli connection down id " + cc.quote(n.ssid), function () {})
            return
        }
        if (cc.knownNets[n.ssid] || n.security === "" || n.security === "--") {
            pAct.runCmd("nmcli device wifi connect " + cc.quote(n.ssid), function () {})
            return
        }
        cc.pendingSsid = n.ssid
        pskInput.text = ""
        if (cc.st) cc.st.textFocus = true
        Qt.callLater(function () { pskInput.forceActiveFocus() })
    }
    function submitPsk() {
        var ssid = cc.pendingSsid
        var psk = pskInput.text
        cc.pendingSsid = ""
        pskInput.text = ""
        if (cc.st) cc.st.textFocus = false
        if (ssid !== "") pAct.runCmd("nmcli device wifi connect " + cc.quote(ssid) + " password " + cc.quote(psk), function () {})
    }
    function clickBtDevice(d) {
        pAct.runCmd("bluetoothctl connect " + d.mac, function () {})
    }

    // ---- power profile --------------------------------------------------------------------
    readonly property string profileText: {
        var s = PowerProfile.toString(PowerProfiles.profile)
        return String(s).toLowerCase()
    }
    readonly property string profileGlyph: {
        if (PowerProfiles.profile === PowerProfile.Performance) return "\uf0e4"
        if (PowerProfiles.profile === PowerProfile.PowerSaver) return "\uf06c"
        return "\uf0e4"
    }
    function cycleProfile() {
        var p = PowerProfiles.profile
        if (p === PowerProfile.PowerSaver) PowerProfiles.profile = PowerProfile.Balanced
        else if (p === PowerProfile.Balanced) PowerProfiles.profile = PowerProfile.Performance
        else PowerProfiles.profile = PowerProfile.PowerSaver
    }

    // ---- panel animation ---------------------------------------------------------------------
    OsuAnim { id: powerAnim; curve: E.outQuint; from: 0; to: 0 }
    OsuAnim { id: netAnim; curve: E.outQuint; from: 0; to: 0 }
    onPanelChanged: {
        powerAnim.run(panel === "power" ? 1 : 0, panel === "power" ? 320 : 240, M.easeEmph)
        netAnim.run(panel === "net" ? 1 : 0, panel === "net" ? 380 : 240, M.easeEmph)
        if (panel === "net") refreshAll()
        else { pendingSsid = ""; if (st) st.textFocus = false }
    }

    // ---- rows & tiles ------------------------------------------------------------------------
    component CcPlate: Rectangle {
        property bool hot: false
        radius: M.radiusS
        color: hot ? MeowColors.surface2 : MeowColors.surface
        border.width: 1
        border.color: hot ? Qt.rgba(MeowColors.accent.r, MeowColors.accent.g, MeowColors.accent.b, 0.85) : MeowColors.border
        Behavior on color { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 200 } }
    }

    component CcRow: Item {
        id: row
        property string glyph: ""
        property string label: ""
        property string value: ""
        property bool accent: false
        signal clicked()
        width: parent ? parent.width : 240
        height: 40

        CcPlate {
            anchors.fill: parent
            hot: rowHover.hovered
        }
        Rectangle {
            anchors.fill: parent
            radius: M.radiusS
            color: MeowColors.accentFill
            opacity: 0.28 * (rowHover.hovered ? 1 : 0)
            visible: opacity > 0.002
            layer.enabled: true
            layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 32; autoPaddingEnabled: true }
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }
        Text {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            visible: row.glyph !== ""
            text: row.glyph
            color: row.accent ? MeowColors.accent : MeowColors.muted
            font.family: T.iconFamily
            font.pixelSize: 14
        }
        Text {
            x: row.glyph !== "" ? 36 : 12
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - (valueText.text !== "" ? valueText.implicitWidth + 24 : 12)
            text: row.label
            elide: Text.ElideRight
            color: row.accent ? MeowColors.accent : MeowColors.text
            font.family: M.fontSans
            font.pixelSize: 14
        }
        Text {
            id: valueText
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: row.value
            color: MeowColors.muted
            font.family: M.fontMono
            font.pixelSize: 11
        }
        HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
        MouseArea { anchors.fill: parent; onClicked: row.clicked() }
    }

    component CcChip: Rectangle {
        id: chip
        property string label: ""
        signal clicked()
        width: chipText.implicitWidth + 20
        height: 26
        radius: M.radiusXs
        color: chipMa.containsMouse ? MeowColors.surface2 : MeowColors.surface
        border.width: 1
        border.color: chipMa.containsMouse ? MeowColors.accent : MeowColors.border
        Behavior on border.color { ColorAnimation { duration: 140 } }
        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: chipMa.containsMouse ? MeowColors.accent : MeowColors.text
            font.family: M.fontMono
            font.pixelSize: 10
        }
        MouseArea {
            id: chipMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component CcSwitch: Item {
        id: sw
        property bool on: false
        signal toggled()
        width: 38
        height: 20
        Rectangle {
            anchors.fill: parent
            radius: 10
            color: sw.on ? MeowColors.accentFill : MeowColors.surface2
            border.width: 1
            border.color: sw.on ? MeowColors.accentFill : MeowColors.border
            Behavior on color { ColorAnimation { duration: 180 } }
            Rectangle {
                y: 3
                width: 14; height: 14
                radius: 7
                color: sw.on ? MeowColors.onFill : MeowColors.muted
                x: sw.on ? parent.width - 17 : 3
                Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            }
        }
        MouseArea { anchors.fill: parent; onClicked: sw.toggled() }
    }

    component CcTile: Item {
        id: tile
        property string glyph: ""
        property string label: ""
        property string value: ""
        property string avatarPath: ""
        property bool lit: false
        property bool expanded: false
        signal clicked()
        width: 135
        height: 76

        CcPlate {
            anchors.fill: parent
            radius: M.radiusM
            hot: tileHover.hovered || tile.expanded
        }
        Rectangle {
            anchors.fill: parent
            radius: M.radiusM
            color: MeowColors.accentFill
            opacity: (tileHover.hovered || tile.expanded ? 1 : 0) * 0.30
            visible: opacity > 0.002
            layer.enabled: true
            layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 36; autoPaddingEnabled: true }
            Behavior on opacity { NumberAnimation { duration: 220 } }
        }

        // content lifts up when clicked (bounce)
        Item {
            id: content
            anchors.fill: parent
            y: -tile.bounceValue * 12

            Text {
                x: 14
                y: 12
                visible: !(tile.avatarPath !== "")
                text: tile.glyph
                color: tile.lit || tile.expanded ? MeowColors.accent : MeowColors.text
                font.family: T.iconFamily
                font.pixelSize: 18
            }
            RoundImage {
                x: 14
                y: 10
                visible: tile.avatarPath !== ""
                width: 24
                height: 24
                corner: 12
                src: tile.avatarPath !== "" ? "file://" + tile.avatarPath : ""
                sourceSize: 48
            }
            Text {
                x: 14
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                width: parent.width - 28
                text: tile.label
                color: MeowColors.muted
                font.family: M.fontMono
                font.pixelSize: 10
                elide: Text.ElideRight
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 14
                y: 12
                text: tile.value
                color: tile.lit || tile.expanded ? MeowColors.accent : MeowColors.muted
                font.family: M.fontMono
                font.pixelSize: 10
            }
        }
        OsuAnim { id: bounceUp; curve: E.outQuad; from: 0; to: 0 }
        OsuAnim { id: bounceDown; curve: M.easeSpring; from: 0; to: 0 }
        property bool rising: false
        readonly property real bounceValue: rising ? bounceUp.value : bounceDown.value
        Connections {
            target: bounceUp
            function onFinished() {
                bounceDown.jump(1)
                bounceDown.run(0, 560, M.easeSpring)
                tile.rising = false
            }
        }
        function bounce() {
            bounceDown.jump(0)
            rising = true
            bounceUp.jump(0)
            bounceUp.run(1, 140, E.outQuad)
        }

        HoverHandler { id: tileHover; cursorShape: Qt.PointingHandCursor }
        MouseArea { anchors.fill: parent; onClicked: tile.clicked() }
    }

    // ---- layout ---------------------------------------------------------------------------------
    Column {
        id: body
        width: parent.width
        spacing: 8

        Text {
            x: 2
            text: "control center"
            color: MeowColors.muted
            font.family: M.fontMono
            font.pixelSize: 11
            font.letterSpacing: 1.2
        }

        // power menu
        Item {
            width: parent.width
            clip: true
            visible: powerAnim.value > 0.001
            height: powerAnim.value * powerCol.implicitHeight
            Column {
                id: powerCol
                width: parent.width
                spacing: 6
                CcRow { glyph: "\uf023"; label: "lock"; onClicked: cc.powerAction("lock") }
                CcRow { glyph: "\uf011"; label: "power off"; onClicked: cc.powerAction("poweroff") }
                CcRow { glyph: "\uf186"; label: "sleep"; onClicked: cc.powerAction("suspend") }
                CcRow { glyph: "\uf021"; label: "reboot"; onClicked: cc.powerAction("reboot") }
            }
        }

        // network panel (scrolls when there are many networks)
        Item {
            width: parent.width
            clip: true
            visible: netAnim.value > 0.001
            height: netAnim.value * Math.min(netCol.implicitHeight, cc.netMaxHeight)
            Flickable {
                id: netFlick
                width: parent.width
                height: Math.min(netCol.implicitHeight, cc.netMaxHeight)
                contentHeight: netCol.implicitHeight
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: netCol
                    width: netFlick.width
                        spacing: 6

                    Item {
                        width: parent.width
                        height: 40
                        CcPlate { anchors.fill: parent; hot: false }
                        Text {
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            text: "\uf1eb"
                            color: cc.wifiOn ? MeowColors.accent : MeowColors.muted
                            font.family: T.iconFamily
                            font.pixelSize: 14
                        }
                        Text {
                            x: 36; anchors.verticalCenter: parent.verticalCenter
                            text: "wi-fi"
                            color: MeowColors.text
                            font.family: M.fontSans
                            font.pixelSize: 14
                        }
                        CcSwitch {
                            anchors.right: parent.right; anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            on: cc.wifiOn
                            onToggled: cc.toggleWifi()
                        }
                    }

                    Item {
                        visible: cc.pendingSsid !== ""
                        width: parent.width
                        height: cc.pendingSsid !== "" ? 40 : 0
                        CcPlate { anchors.fill: parent; hot: true }
                        TextInput {
                            id: pskInput
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 24
                            color: MeowColors.text
                            font.family: M.fontMono
                            font.pixelSize: 13
                            echoMode: TextInput.Password
                            clip: true
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: pskInput.text === ""
                                text: "password · " + cc.pendingSsid + " ↵"
                                color: MeowColors.muted
                                font.family: M.fontMono
                                font.pixelSize: 12
                            }
                            Keys.onReturnPressed: cc.submitPsk()
                            Keys.onEnterPressed: cc.submitPsk()
                            Keys.onEscapePressed: cc.pendingSsid = ""
                        }
                    }

                    Repeater {
                        model: cc.wifiOn ? cc.wifiNets : []
                        delegate: CcRow {
                            required property var modelData
                            glyph: modelData.inUse ? "\uf1eb" : (modelData.security !== "" && modelData.security !== "--" ? "\uf023" : "")
                            label: modelData.ssid
                            value: modelData.inUse ? "connected" : (modelData.signal + "%")
                            accent: modelData.inUse === true
                            onClicked: cc.clickNetwork(modelData)
                        }
                    }
                    Text {
                        visible: !cc.wifiOn || cc.wifiNets.length === 0
                        x: 2
                        text: cc.wifiOn ? "no networks" : "wi-fi off"
                        color: MeowColors.muted
                        font.family: M.fontMono
                        font.pixelSize: 11
                    }

                    Item {
                        width: parent.width
                        height: 40
                        CcPlate { anchors.fill: parent; hot: false }
                        Text {
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            text: "\uf294"
                            color: cc.btOn ? MeowColors.accent : MeowColors.muted
                            font.family: T.iconFamily
                            font.pixelSize: 14
                        }
                        Text {
                            x: 36; anchors.verticalCenter: parent.verticalCenter
                            text: "bluetooth"
                            color: MeowColors.text
                            font.family: M.fontSans
                            font.pixelSize: 14
                        }
                        CcSwitch {
                            anchors.right: parent.right; anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            on: cc.btOn
                            onToggled: cc.toggleBt()
                        }
                    }

                    Repeater {
                        model: cc.btOn ? cc.btDevs : []
                        delegate: CcRow {
                            required property var modelData
                            glyph: "\uf294"
                            label: modelData.name
                            value: ""
                            onClicked: cc.clickBtDevice(modelData)
                        }
                    }
                    Text {
                        visible: !cc.btOn || cc.btDevs.length === 0
                        x: 2
                        text: cc.btOn ? "no paired devices" : "bluetooth off"
                        color: MeowColors.muted
                        font.family: M.fontMono
                        font.pixelSize: 11
                    }
                }
            }
        }

        // 2x2 tiles
        Grid {
            columns: 2
            columnSpacing: 10
            rowSpacing: 10

            CcTile {
                glyph: "\uf011"
                label: "power"
                expanded: cc.panel === "power"
                onClicked: if (cc.st) cc.st.toggleCcPanel("power")
            }
            CcTile {
                glyph: cc.profileGlyph
                label: "power mode"
                value: cc.profileText
                lit: PowerProfiles.profile !== PowerProfile.Balanced
                onClicked: cc.cycleProfile()
            }
            CcTile {
                glyph: "\uf1eb"
                label: "network"
                value: cc.wifiOn ? "wifi on" : "wifi off"
                lit: cc.wifiOn
                expanded: cc.panel === "net"
                onClicked: if (cc.st) cc.st.toggleCcPanel("net")
            }
            CcTile {
                id: quietTile
                glyph: cc.st && cc.st.dnd ? "\uf1f7" : "\uf0f3"
                label: "mute"
                value: cc.st ? (cc.st.dnd ? "to list only" : "toasts on") : ""
                lit: cc.st ? cc.st.dnd : false
                onClicked: { if (cc.st) { cc.st.setDnd(!cc.st.dnd); quietTile.bounce() } }
            }
        }
    }

    Component.onCompleted: refreshAll()
}
