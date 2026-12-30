import QtQuick
import Quickshell
import Quickshell.Io

/**
 * SystemPanel — Wi-Fi / Bluetooth / power-profile flyout.
 * Opened from the bar network chip (or the neon:system global shortcut).
 */
PanelWindow {
    id: sp
    anchors { top: true; right: true }
    margins { top: 2; right: 12 }
    implicitWidth: 392
    implicitHeight: content.implicitHeight + 32
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: true
    visible: shell ? shell.sysExpanded : false
    color: "transparent"

    property var shell: null
    property string tab: "wifi"          // wifi | bt | power

    Theme { id: c }

    // ================= Wi-Fi state =================
    property bool netBusy: false
    property bool netConnecting: false
    property bool wifiPresent: false
    property bool wifiRadio: true
    property bool netUp: false
    property string netType: "none"
    property string netDevice: ""
    property string netName: ""
    property var networks: []
    property bool showPw: false
    property string wifiFor: ""
    property string wifiTarget: ""
    property bool wifiTargetSecured: false
    property string wifiMsg: ""
    property bool wifiMsgOk: false

    // ================= Bluetooth state =================
    property bool btAvailable: false
    property bool btPowered: false
    property string btAlias: ""
    property var btDevices: []
    property bool btScanning: false
    property string btBusyMac: ""
    property string btMsg: ""
    property bool btMsgOk: false

    // ================= Power state =================
    property bool powerAvailable: false
    property string powerActive: ""
    property var powerProfiles: []
    property bool powerBusy: false
    property string powerTarget: ""
    property string powerMsg: ""
    property bool powerMsgOk: false
    readonly property var visibleProfiles: {
        const avail = sp.powerProfiles || [];
        const order = ["performance", "balanced", "power-saver"];
        if (avail.length === 0) return order;
        return order.filter(p => avail.indexOf(p) !== -1);
    }

    function script(name) { return sp.shell ? sp.shell.neonDir + name : ""; }
    function parseKv(text) {
        const out = {};
        const lines = String(text).split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line) continue;
            const p = line.indexOf("=");
            if (p > 0) out[line.slice(0, p).trim()] = line.slice(p + 1).trim();
        }
        return out;
    }

    Shortcut {
        sequence: "Escape"
        onActivated: {
            if (sp.showPw) sp.cancelPw();
            else if (sp.shell) sp.shell.sysExpanded = false;
        }
    }

    onVisibleChanged: {
        if (visible) {
            sp.wifiMsg = ""; sp.btMsg = ""; sp.powerMsg = "";
            if (tab === "wifi") sp.refreshNet(true);
            else if (tab === "bt") sp.refreshBt();
            else sp.refreshPower();
        } else {
            sp.cancelPw();
            sp.btMsg = ""; sp.powerMsg = "";
        }
    }
    onTabChanged: {
        if (!visible) return;
        if (tab === "wifi") sp.refreshNet(true);
        else if (tab === "bt") sp.refreshBt();
        else sp.refreshPower();
    }
    onShowPwChanged: {
        if (showPw) Qt.callLater(function() { wifiInput.forceActiveFocus(); });
    }

    // ================= Wi-Fi backend =================
    function refreshNet(rescan) {
        if (!sp.shell) return;
        if (!netStatusProc.running) {
            netStatusProc.command = ["bash", sp.script("neon-net.sh"), "status"];
            netStatusProc.running = true;
        }
        if (!netListProc.running) {
            netListProc.command = rescan
                ? ["bash", sp.script("neon-net.sh"), "list", "rescan"]
                : ["bash", sp.script("neon-net.sh"), "list"];
            sp.netBusy = true;
            netListProc.running = true;
        }
    }
    function applyNetStatus(text) {
        const out = sp.parseKv(text);
        sp.wifiPresent = out.wifi === "1";
        sp.wifiRadio = out.radio === "1";
        sp.netUp = out.up === "1";
        sp.netType = out.type || "none";
        sp.netDevice = out.device || "";
        sp.netName = out.connection || "";
    }
    function applyNetList(text) {
        const lines = String(text).split("\n");
        const out = [];
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (!line) continue;
            const f = line.split("\t");
            if (f.length < 5) continue;
            out.push({
                active: f[0] === "1",
                ssid: f[1],
                signal: parseInt(f[2]) || 0,
                secured: f[3] === "1",
                saved: f[4] === "1"
            });
        }
        sp.networks = out;
        sp.netBusy = false;
    }
    Process {
        id: netStatusProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: sp.applyNetStatus(text)
        }
    }
    Process {
        id: netListProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: sp.applyNetList(text)
        }
    }
    Timer {
        interval: 6000
        repeat: true
        running: sp.visible && sp.tab === "wifi"
        onTriggered: if (!sp.netConnecting && !netListProc.running) sp.refreshNet(false)
    }

    function askPassword(ssid) {
        sp.wifiFor = ssid;
        sp.showPw = true;
        sp.wifiMsg = "";
        sp.wifiMsgOk = false;
        wifiInput.text = "";
    }
    function cancelPw() {
        sp.showPw = false;
        sp.wifiFor = "";
        if (typeof wifiInput !== "undefined") wifiInput.text = "";
    }
    function selectNetwork(n) {
        if (!n || sp.netConnecting) return;
        sp.wifiMsg = "";
        sp.wifiMsgOk = false;
        if (n.active) return;
        if (n.secured && !n.saved) {
            sp.askPassword(n.ssid);
        } else {
            sp.showPw = false;
            sp.wifiFor = "";
            sp.connectWifi(n.ssid, "", n.secured === true);
        }
    }
    function connectWifi(ssid, pass, secured) {
        if (!sp.shell || sp.netConnecting) return;
        sp.wifiTarget = ssid;
        sp.wifiTargetSecured = secured === true;
        sp.netConnecting = true;
        sp.wifiMsg = "正在连接 " + ssid + " …";
        sp.wifiMsgOk = true;
        const cmd = ["bash", sp.script("neon-net.sh"), "connect", ssid];
        if (pass) cmd.push(pass);
        wifiConnectProc.command = cmd;
        wifiConnectProc.running = true;
    }
    function submitPassword() {
        if (sp.wifiFor === "" || sp.netConnecting) return;
        sp.connectWifi(sp.wifiFor, wifiInput.text, true);
    }
    Process {
        id: wifiConnectProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const t = String(text).trim();
                const ok = t.indexOf("OK") === 0;
                sp.netConnecting = false;
                if (ok) {
                    sp.wifiMsg = t.replace(/^OK\s*/, "") || "已连接";
                    sp.wifiMsgOk = true;
                    sp.showPw = false;
                    sp.wifiFor = "";
                    wifiInput.text = "";
                    sp.refreshNet(true);
                } else {
                    sp.wifiMsg = t.replace(/^ERR\s*/, "") || "连接失败";
                    sp.wifiMsgOk = false;
                    if (sp.wifiTargetSecured) {
                        if (!sp.showPw) {
                            sp.showPw = true;
                            sp.wifiFor = sp.wifiTarget;
                            wifiInput.text = "";
                        }
                    } else {
                        sp.showPw = false;
                        sp.wifiFor = "";
                    }
                    sp.refreshNet(false);
                }
            }
        }
    }
    function toggleWifiRadio() {
        if (!sp.wifiPresent || wifiToggleProc.running) return;
        sp.wifiMsg = "";
        wifiToggleProc.command = ["bash", sp.script("neon-net.sh"), "toggle"];
        wifiToggleProc.running = true;
    }
    Process {
        id: wifiToggleProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const t = String(text).trim();
                sp.wifiMsgOk = t.indexOf("OK") === 0;
                sp.wifiMsg = t.replace(/^(OK|ERR)\s*/, "");
                sp.refreshNet(false);
            }
        }
    }

    // ================= Bluetooth backend =================
    function refreshBt() {
        if (!sp.shell) return;
        if (!btStatusProc.running) {
            btStatusProc.command = ["bash", sp.script("neon-bt.sh"), "status"];
            btStatusProc.running = true;
        }
        if (!btDevicesProc.running) {
            btDevicesProc.command = ["bash", sp.script("neon-bt.sh"), "devices"];
            btDevicesProc.running = true;
        }
    }
    function applyBtStatus(text) {
        const out = sp.parseKv(text);
        sp.btAvailable = out.available === "1";
        sp.btPowered = out.powered === "1";
        sp.btAlias = out.alias || "";
    }
    function applyBtDevices(text) {
        const lines = String(text).split("\n");
        const out = [];
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (!line) continue;
            const f = line.split("\t");
            if (f.length < 4) continue;
            out.push({
                mac: f[0],
                name: f[1],
                connected: f[2] === "1",
                paired: f[3] === "1"
            });
        }
        sp.btDevices = out;
    }
    Process {
        id: btStatusProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: sp.applyBtStatus(text)
        }
    }
    Process {
        id: btDevicesProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: sp.applyBtDevices(text)
        }
    }
    Timer {
        interval: 7000
        repeat: true
        running: sp.visible && sp.tab === "bt" && !sp.btScanning
        onTriggered: sp.refreshBt()
    }

    function toggleBt() {
        if (!sp.btAvailable || btToggleProc.running) return;
        sp.btMsg = "";
        btToggleProc.command = ["bash", sp.script("neon-bt.sh"), "toggle"];
        btToggleProc.running = true;
    }
    Process {
        id: btToggleProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const t = String(text).trim();
                sp.btMsgOk = t.indexOf("OK") === 0;
                sp.btMsg = t.replace(/^(OK|ERR)\s*/, "");
                sp.refreshBt();
            }
        }
    }
    function scanBt() {
        if (!sp.btAvailable || !sp.btPowered || sp.btScanning) return;
        sp.btScanning = true;
        sp.btMsg = "正在扫描附近设备（约 8 秒）…";
        sp.btMsgOk = true;
        btScanProc.command = ["bash", sp.script("neon-bt.sh"), "scan"];
        btScanProc.running = true;
    }
    Process {
        id: btScanProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const t = String(text).trim();
                sp.btScanning = false;
                sp.btMsgOk = t.indexOf("OK") === 0;
                sp.btMsg = sp.btMsgOk ? "扫描完成" : t.replace(/^ERR\s*/, "");
                sp.refreshBt();
            }
        }
    }
    function toggleBtDevice(d) {
        if (!d || sp.btBusyMac !== "") return;
        if (!sp.btAvailable || !sp.btPowered) return;
        sp.btBusyMac = d.mac;
        sp.btMsg = (d.connected ? "正在断开 " : "正在连接 ") + d.name + " …";
        sp.btMsgOk = true;
        btConnectProc.command = ["bash", sp.script("neon-bt.sh"), "connect", d.mac];
        btConnectProc.running = true;
    }
    Process {
        id: btConnectProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const t = String(text).trim();
                sp.btBusyMac = "";
                sp.btMsgOk = t.indexOf("OK") === 0;
                sp.btMsg = t.replace(/^(OK|ERR)\s*/, "");
                sp.refreshBt();
            }
        }
    }

    // ================= Power backend =================
    function refreshPower() {
        if (!sp.shell || powerProc.running) return;
        powerProc.command = ["bash", sp.script("neon-power.sh"), "status"];
        powerProc.running = true;
    }
    function applyPowerStatus(text) {
        const lines = String(text).split("\n");
        const out = {};
        const profiles = [];
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line) continue;
            if (line.indexOf("profile=") === 0) {
                const p = line.slice(8).trim();
                if (p) profiles.push(p);
                continue;
            }
            const eq = line.indexOf("=");
            if (eq > 0) out[line.slice(0, eq).trim()] = line.slice(eq + 1).trim();
        }
        sp.powerAvailable = out.available === "1";
        sp.powerActive = out.active || "";
        sp.powerProfiles = profiles;
    }
    Process {
        id: powerProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: sp.applyPowerStatus(text)
        }
    }
    Timer {
        interval: 10000
        repeat: true
        running: sp.visible && sp.tab === "power"
        onTriggered: sp.refreshPower()
    }
    function setPower(p) {
        if (!sp.powerAvailable || sp.powerBusy || p === sp.powerActive) return;
        sp.powerBusy = true;
        sp.powerTarget = p;
        sp.powerMsg = "正在切换到 " + sp.profileZh(p) + " …";
        sp.powerMsgOk = true;
        powerSetProc.command = ["bash", sp.script("neon-power.sh"), "set", p];
        powerSetProc.running = true;
    }
    Process {
        id: powerSetProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const t = String(text).trim();
                const ok = t.indexOf("OK") === 0;
                sp.powerBusy = false;
                sp.powerMsgOk = ok;
                sp.powerMsg = ok
                    ? "已切换到 " + sp.profileZh(sp.powerTarget)
                    : (t.replace(/^ERR\s*/, "") || "切换失败");
                sp.refreshPower();
            }
        }
    }
    function profileZh(p) {
        return p === "performance" ? "性能模式" : (p === "power-saver" ? "省电模式" : "均衡模式");
    }
    function profileEn(p) {
        return p === "performance" ? "PERFORMANCE" : (p === "power-saver" ? "POWER SAVER" : "BALANCED");
    }
    function profileDesc(p) {
        return p === "performance" ? "性能优先 · 更高功耗"
            : (p === "power-saver" ? "省电优先 · 降低功耗" : "均衡调度 · 日常推荐");
    }
    function profileAccent(p) {
        return p === "performance" ? c.magenta : (p === "power-saver" ? c.lime : c.cyan);
    }

    // ================= UI =================
    Rectangle {
        anchors.fill: parent
        radius: 18
        color: c.panel
        opacity: 0.97
        border.width: 1
        border.color: c.cyan
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 20; rightMargin: 20 }
        height: 2
        radius: 1
        gradient: Gradient {
            GradientStop { position: 0; color: c.cyan }
            GradientStop { position: 1; color: c.magenta }
        }
    }

    Column {
        id: content
        x: 18
        y: 16
        width: parent.width - 36
        spacing: 0

        // ---------------- Header ----------------
        Item {
            width: parent.width
            height: 24
            Text {
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: "SYSTEM // CONTROL"
                font.family: c.font
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 2
                color: c.cyan
            }
            Rectangle {
                width: 22; height: 22; radius: 7
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                color: sysClose.containsMouse ? c.card : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }
                Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 11; color: c.dim }
                MouseArea {
                    id: sysClose; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (sp.shell) sp.shell.sysExpanded = false
                }
            }
        }

        Item { height: 12; width: 1 }

        // ---------------- Tabs ----------------
        Row {
            width: parent.width
            spacing: 6
            Repeater {
                model: [
                    { id: "wifi", label: "Wi-Fi", ic: "󰖩" },
                    { id: "bt", label: "蓝牙", ic: "󰂯" },
                    { id: "power", label: "电源", ic: "󰓅" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool active: sp.tab === modelData.id
                    width: (content.width - 12) / 3
                    height: 32
                    radius: 9
                    color: active ? "#0e2e42" : c.card
                    border.width: 1
                    border.color: active ? c.cyan : c.border
                    Behavior on color { ColorAnimation { duration: 100 } }
                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            y: Math.round((parent.height - height) / 2)
                            text: modelData.ic
                            font.family: c.font
                            font.pixelSize: 12
                            color: active ? c.cyan : c.dim
                        }
                        Text {
                            y: Math.round((parent.height - height) / 2)
                            text: modelData.label
                            font.family: c.fontUi
                            font.pixelSize: 10
                            font.bold: active
                            color: active ? c.cyan : c.dim
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sp.tab = modelData.id
                    }
                }
            }
        }

        Item { height: 12; width: 1 }

        // ================= WIFI TAB =================
        Column {
            visible: sp.tab === "wifi"
            width: parent.width
            spacing: 0

            // current connection card + radio toggle
            Rectangle {
                width: parent.width
                height: 50
                radius: 10
                color: c.card
                border.width: 1
                border.color: c.border
                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: sp.netUp ? (sp.netType === "wifi" ? "󰖩" : (sp.netType === "ethernet" ? "󰈀" : "󰖟")) : "󰖪"
                    font.family: c.font
                    font.pixelSize: 16
                    color: sp.netUp ? c.lime : c.faint
                }
                Column {
                    anchors { left: parent.left; leftMargin: 38; right: parent.right; rightMargin: 58; verticalCenter: parent.verticalCenter }
                    spacing: 1
                    Text {
                        width: parent.width
                        text: sp.netUp ? (sp.netName !== "" ? sp.netName : "已连接") : "未连接网络"
                        font.family: c.fontUi
                        font.pixelSize: 11
                        font.bold: true
                        color: sp.netUp ? c.text : c.dim
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: sp.netDevice !== "" ? (sp.netType + " · " + sp.netDevice) : (sp.wifiPresent ? "NO ACTIVE LINK" : "NO WIFI ADAPTER")
                        font.family: c.font
                        font.pixelSize: 8
                        color: c.faint
                        elide: Text.ElideRight
                    }
                }
                Rectangle {
                    visible: sp.wifiPresent
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    width: 38; height: 20; radius: 10
                    color: sp.wifiRadio ? c.cyan : c.faint
                    opacity: sp.wifiRadio ? 0.22 : 0.16
                    border.width: 1
                    border.color: sp.wifiRadio ? c.cyan : c.faint
                    Rectangle {
                        width: 14; height: 14; radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        x: sp.wifiRadio ? 20 : 4
                        color: sp.wifiRadio ? c.cyan : c.dim
                        Behavior on x { NumberAnimation { duration: 120 } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sp.toggleWifiRadio()
                    }
                }
            }

            Item { height: 12; width: 1 }

            // networks header
            Item {
                visible: sp.wifiPresent
                width: parent.width
                height: 16
                Text {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: "WIFI NETWORKS"
                    font.family: c.font
                    font.pixelSize: 8
                    font.bold: true
                    font.letterSpacing: 2
                    color: c.dim
                }
                Text {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: sp.netBusy ? "SCANNING…" : "REFRESH ↻"
                    font.family: c.font
                    font.pixelSize: 8
                    font.bold: true
                    color: sp.netBusy ? c.faint : (refreshNetArea.containsMouse ? c.cyan : c.dim)
                    MouseArea {
                        id: refreshNetArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: sp.netBusy ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onClicked: if (!sp.netBusy) sp.refreshNet(true)
                    }
                }
            }
            Item { height: 8; width: 1; visible: sp.wifiPresent }

            // no adapter
            Rectangle {
                visible: !sp.wifiPresent
                width: parent.width
                height: 62
                radius: 10
                color: c.card
                border.width: 1
                border.color: c.border
                Column {
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "未检测到无线网卡"
                        font.family: c.fontUi
                        font.pixelSize: 11
                        color: c.dim
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: sp.netDevice !== "" ? "当前通过 " + sp.netDevice + " 有线连接" : "请检查无线网卡驱动"
                        font.family: c.fontUi
                        font.pixelSize: 9
                        color: c.faint
                    }
                }
            }

            // radio off
            Rectangle {
                visible: sp.wifiPresent && !sp.wifiRadio
                width: parent.width
                height: 56
                radius: 10
                color: c.card
                border.width: 1
                border.color: c.border
                Text {
                    anchors.centerIn: parent
                    text: "Wi-Fi 已关闭 · 点击右上角开关启用"
                    font.family: c.fontUi
                    font.pixelSize: 10
                    color: c.dim
                }
            }

            // network list
            Column {
                visible: sp.wifiPresent && sp.wifiRadio
                width: parent.width
                spacing: 5
                Repeater {
                    model: sp.networks.slice(0, 7)
                    delegate: Rectangle {
                        id: netRow
                        required property var modelData
                        readonly property bool active: modelData ? modelData.active === true : false
                        readonly property bool hov: netRowArea.containsMouse
                        width: parent.width
                        height: 40
                        radius: 9
                        color: netRow.active ? "#0e2e42" : (netRow.hov ? c.panelGlass : c.card)
                        border.width: 1
                        border.color: netRow.active ? c.cyan : (netRow.hov ? c.cyan : c.border)
                        Behavior on color { ColorAnimation { duration: 100 } }
                        Text {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰖩"
                            font.family: c.font
                            font.pixelSize: 13
                            color: netRow.active ? c.cyan : (netRow.modelData.signal >= 50 ? c.dim : c.faint)
                        }
                        Text {
                            anchors { left: parent.left; leftMargin: 36; right: parent.right; rightMargin: 70; verticalCenter: parent.verticalCenter }
                            text: netRow.modelData.ssid
                            font.family: c.fontUi
                            font.pixelSize: 11
                            font.bold: netRow.active
                            color: netRow.active ? c.cyan : c.text
                            elide: Text.ElideRight
                        }
                        Item {
                            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            width: netBadge.width
                            height: 14
                            Row {
                                id: netBadge
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Text {
                                    visible: netRow.modelData.secured
                                    text: "󰌾"
                                    font.family: c.font
                                    font.pixelSize: 10
                                    color: netRow.active ? c.cyan : c.faint
                                }
                                Text {
                                    text: netRow.active ? "已连接" : (netRow.modelData.saved ? "已保存" : netRow.modelData.signal + "%")
                                    font.family: c.fontUi
                                    font.pixelSize: 8
                                    color: netRow.active ? c.cyan : c.faint
                                }
                            }
                        }
                        MouseArea {
                            id: netRowArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: sp.selectNetwork(netRow.modelData)
                        }
                    }
                }
                Text {
                    visible: sp.networks.length === 0
                    width: parent.width
                    height: 40
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: sp.netBusy ? "正在扫描附近网络…" : "未发现可用网络"
                    font.family: c.fontUi
                    font.pixelSize: 10
                    color: c.faint
                }
            }

            // password prompt
            Rectangle {
                visible: sp.showPw
                width: parent.width
                height: 74
                radius: 10
                color: c.panelGlass
                border.width: 1
                border.color: c.cyan

                Text {
                    x: 12; y: 9
                    width: parent.width - 70
                    text: "连接到 " + sp.wifiFor
                    font.family: c.fontUi
                    font.pixelSize: 10
                    font.bold: true
                    color: c.text
                    elide: Text.ElideRight
                }
                Text {
                    anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: 9 }
                    text: "取消"
                    font.family: c.fontUi
                    font.pixelSize: 9
                    color: pwCancelArea.containsMouse ? c.magenta : c.dim
                    MouseArea {
                        id: pwCancelArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sp.cancelPw()
                    }
                }
                Rectangle {
                    x: 12; y: 30
                    width: parent.width - 24 - 82
                    height: 34
                    radius: 8
                    color: c.bg
                    border.width: 1
                    border.color: wifiInput.activeFocus ? c.cyan : c.border
                    TextInput {
                        id: wifiInput
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        color: c.text
                        selectionColor: c.cyan
                        selectedTextColor: c.bg
                        font.family: c.font
                        font.pixelSize: 11
                        echoMode: TextInput.Password
                        passwordCharacter: "●"
                        clip: true
                        onAccepted: sp.submitPassword()
                        Keys.onEscapePressed: sp.cancelPw()
                    }
                }
                Rectangle {
                    x: parent.width - 12 - 74
                    y: 30
                    width: 74
                    height: 34
                    radius: 8
                    color: sp.netConnecting ? c.faint : c.cyan
                    opacity: (pwBtnArea.containsMouse && !sp.netConnecting) ? 1.0 : 0.88
                    Text {
                        anchors.centerIn: parent
                        text: sp.netConnecting ? "…" : "连接"
                        font.family: c.fontUi
                        font.pixelSize: 10
                        font.bold: true
                        color: c.bg
                    }
                    MouseArea {
                        id: pwBtnArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sp.submitPassword()
                    }
                }
            }

            Text {
                visible: sp.wifiMsg !== ""
                width: parent.width
                text: sp.wifiMsg
                wrapMode: Text.Wrap
                topPadding: 6
                font.family: c.fontUi
                font.pixelSize: 9
                color: sp.wifiMsgOk ? c.cyan : c.magenta
            }
        }

        // ================= BLUETOOTH TAB =================
        Column {
            visible: sp.tab === "bt"
            width: parent.width
            spacing: 0

            Rectangle {
                width: parent.width
                height: 50
                radius: 10
                color: c.card
                border.width: 1
                border.color: c.border
                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰂯"
                    font.family: c.font
                    font.pixelSize: 16
                    color: sp.btAvailable && sp.btPowered ? c.cyan : c.faint
                }
                Column {
                    anchors { left: parent.left; leftMargin: 38; right: parent.right; rightMargin: 58; verticalCenter: parent.verticalCenter }
                    spacing: 1
                    Text {
                        width: parent.width
                        text: sp.btAvailable ? (sp.btAlias !== "" ? sp.btAlias : "Bluetooth") : "未检测到蓝牙适配器"
                        font.family: c.fontUi
                        font.pixelSize: 11
                        font.bold: true
                        color: sp.btAvailable ? c.text : c.dim
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: sp.btAvailable ? (sp.btPowered ? "已开启 · 可连接设备" : "已关闭") : "bluetoothd 未运行或无蓝牙硬件"
                        font.family: c.fontUi
                        font.pixelSize: 9
                        color: c.faint
                        elide: Text.ElideRight
                    }
                }
                Rectangle {
                    visible: sp.btAvailable
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    width: 38; height: 20; radius: 10
                    color: sp.btPowered ? c.cyan : c.faint
                    opacity: sp.btPowered ? 0.22 : 0.16
                    border.width: 1
                    border.color: sp.btPowered ? c.cyan : c.faint
                    Rectangle {
                        width: 14; height: 14; radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        x: sp.btPowered ? 20 : 4
                        color: sp.btPowered ? c.cyan : c.dim
                        Behavior on x { NumberAnimation { duration: 120 } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sp.toggleBt()
                    }
                }
            }

            Item { height: 12; width: 1 }

            Item {
                visible: sp.btAvailable
                width: parent.width
                height: 16
                Text {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: "DEVICES"
                    font.family: c.font
                    font.pixelSize: 8
                    font.bold: true
                    font.letterSpacing: 2
                    color: c.dim
                }
                Text {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: sp.btScanning ? "SCANNING…" : "SCAN ↻"
                    font.family: c.font
                    font.pixelSize: 8
                    font.bold: true
                    color: !sp.btPowered ? c.faint : (btScanArea.containsMouse ? c.cyan : c.dim)
                    MouseArea {
                        id: btScanArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: sp.btPowered && !sp.btScanning
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: sp.scanBt()
                    }
                }
            }
            Item { height: 8; width: 1; visible: sp.btAvailable }

            Rectangle {
                visible: sp.btAvailable && !sp.btPowered
                width: parent.width
                height: 56
                radius: 10
                color: c.card
                border.width: 1
                border.color: c.border
                Text {
                    anchors.centerIn: parent
                    text: "蓝牙已关闭 · 点击右上角开关启用"
                    font.family: c.fontUi
                    font.pixelSize: 10
                    color: c.dim
                }
            }

            Column {
                visible: sp.btAvailable && sp.btPowered
                width: parent.width
                spacing: 5
                Repeater {
                    model: sp.btDevices.slice(0, 7)
                    delegate: Rectangle {
                        id: btRow
                        required property var modelData
                        readonly property bool hov: btRowArea.containsMouse
                        readonly property bool busy: sp.btBusyMac === modelData.mac
                        width: parent.width
                        height: 42
                        radius: 9
                        color: modelData.connected ? "#0e2e42" : (hov ? c.panelGlass : c.card)
                        border.width: 1
                        border.color: modelData.connected ? c.cyan : (hov ? c.cyan : c.border)
                        Behavior on color { ColorAnimation { duration: 100 } }
                        Text {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.connected ? "󰂱" : "󰂯"
                            font.family: c.font
                            font.pixelSize: 13
                            color: modelData.connected ? c.cyan : c.dim
                        }
                        Column {
                            anchors { left: parent.left; leftMargin: 36; right: parent.right; rightMargin: 64; verticalCenter: parent.verticalCenter }
                            spacing: 1
                            Text {
                                width: parent.width
                                text: modelData.name
                                font.family: c.fontUi
                                font.pixelSize: 10
                                font.bold: modelData.connected
                                color: modelData.connected ? c.cyan : c.text
                                elide: Text.ElideRight
                            }
                            Text {
                                text: modelData.mac
                                font.family: c.font
                                font.pixelSize: 7
                                color: c.faint
                            }
                        }
                        Text {
                            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            text: btRow.busy ? "…" : (modelData.connected ? "已连接" : (modelData.paired ? "已配对" : "可用"))
                            font.family: c.fontUi
                            font.pixelSize: 8
                            color: modelData.connected ? c.cyan : c.faint
                        }
                        MouseArea {
                            id: btRowArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: sp.toggleBtDevice(btRow.modelData)
                        }
                    }
                }
                Text {
                    visible: sp.btDevices.length === 0
                    width: parent.width
                    height: 44
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: sp.btScanning ? "正在扫描附近设备…" : "没有已配对设备 · 点击 SCAN 扫描"
                    font.family: c.fontUi
                    font.pixelSize: 10
                    color: c.faint
                }
            }

            Text {
                visible: sp.btMsg !== ""
                width: parent.width
                text: sp.btMsg
                wrapMode: Text.Wrap
                topPadding: 6
                font.family: c.fontUi
                font.pixelSize: 9
                color: sp.btMsgOk ? c.cyan : c.magenta
            }
        }

        // ================= POWER TAB =================
        Column {
            visible: sp.tab === "power"
            width: parent.width
            spacing: 0

            Item {
                width: parent.width
                height: 16
                Text {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: "POWER PROFILE"
                    font.family: c.font
                    font.pixelSize: 8
                    font.bold: true
                    font.letterSpacing: 2
                    color: c.dim
                }
                Text {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: sp.powerAvailable ? sp.profileEn(sp.powerActive) : "UNAVAILABLE"
                    font.family: c.font
                    font.pixelSize: 8
                    font.bold: true
                    color: sp.powerAvailable ? c.cyan : c.magenta
                }
            }
            Item { height: 8; width: 1 }

            Rectangle {
                visible: !sp.powerAvailable
                width: parent.width
                height: 66
                radius: 10
                color: c.card
                border.width: 1
                border.color: c.border
                Column {
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "电源模式服务不可用"
                        font.family: c.fontUi
                        font.pixelSize: 11
                        color: c.dim
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "请确认 power-profiles-daemon 正在运行"
                        font.family: c.fontUi
                        font.pixelSize: 9
                        color: c.faint
                    }
                }
            }

            Column {
                visible: sp.powerAvailable
                width: parent.width
                spacing: 6
                Repeater {
                    model: sp.visibleProfiles
                    delegate: Rectangle {
                        id: powerRow
                        required property string modelData
                        readonly property bool active: sp.powerActive === modelData
                        readonly property bool hov: powerArea.containsMouse
                        readonly property color accent: sp.profileAccent(modelData)
                        width: parent.width
                        height: 54
                        radius: 10
                        color: active ? "#0e2e42" : (hov ? c.panelGlass : c.card)
                        border.width: 1
                        border.color: active ? accent : (hov ? accent : c.border)
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Rectangle {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16; height: 16; radius: 8
                            color: "transparent"
                            border.width: 2
                            border.color: active ? powerRow.accent : c.faint
                            Rectangle {
                                visible: powerRow.active
                                anchors.centerIn: parent
                                width: 8; height: 8; radius: 4
                                color: powerRow.accent
                            }
                        }
                        Column {
                            anchors { left: parent.left; leftMargin: 40; right: parent.right; rightMargin: 96; verticalCenter: parent.verticalCenter }
                            spacing: 2
                            Text {
                                text: sp.profileZh(powerRow.modelData)
                                font.family: c.fontUi
                                font.pixelSize: 11
                                font.bold: powerRow.active
                                color: powerRow.active ? powerRow.accent : c.text
                            }
                            Text {
                                text: sp.profileDesc(powerRow.modelData)
                                font.family: c.fontUi
                                font.pixelSize: 9
                                color: c.faint
                            }
                        }
                        Text {
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            text: powerRow.active ? "ACTIVE" : sp.profileEn(powerRow.modelData)
                            font.family: c.font
                            font.pixelSize: 8
                            font.bold: true
                            color: powerRow.active ? powerRow.accent : c.faint
                        }
                        MouseArea {
                            id: powerArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: sp.setPower(powerRow.modelData)
                        }
                    }
                }
            }

            Text {
                visible: sp.powerMsg !== ""
                width: parent.width
                text: sp.powerMsg
                wrapMode: Text.Wrap
                topPadding: 6
                font.family: c.fontUi
                font.pixelSize: 9
                color: sp.powerMsgOk ? c.cyan : c.magenta
            }
        }
    }
}
