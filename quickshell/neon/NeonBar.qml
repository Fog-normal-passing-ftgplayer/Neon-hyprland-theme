import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    margins { top: 10; left: 12; right: 12 }
    implicitHeight: 48
    exclusiveZone: 58
    aboveWindows: true
    focusable: false
    color: "transparent"

    property var shell: null
    property var np: null

    Theme { id: c }

    // ---------------- workspace state ----------------
    property int wsTick: 0          // re-evaluation tick, covers models without change signals
    property var wsInfo: {
        const _tick = bar.wsTick;
        const out = [];
        const model = Hyprland.workspaces;
        const list = (model && model.values) ? model.values : [];
        for (let i = 0; i < list.length; i++) {
            const w = list[i];
            out.push({
                id: w.id,
                windows: (w.lastIpcObject && w.lastIpcObject.windows) ? w.lastIpcObject.windows : 0
            });
        }
        return out;
    }
    readonly property var wsIds: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
    property int currentWs: (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id > 0) ? Hyprland.focusedWorkspace.id : 1

    Timer {
        interval: 1500
        repeat: true
        running: true
        onTriggered: bar.wsTick++
    }

    function wsOccupied(id) {
        for (let i = 0; i < wsInfo.length; i++) {
            if (wsInfo[i].id === id && wsInfo[i].windows > 0) return true;
        }
        return false;
    }
    function focusWs(id) {
        // Hyprland 0.57 runs Lua configs: raw "workspace N" strings are not valid Lua.
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + id + " })"]);
    }
    function barVal(i) {
        if (!np || !np.bars) return 0;
        const v = np.bars[i];
        return (typeof v === "number") ? v : 0;
    }

    // ---------------- weather helpers ----------------
    function weatherKind(code) {
        const k = parseInt(code) || 0;
        if (k === 0) return "unknown";
        if (k === 113) return "sun";
        if (k === 116) return "partly";
        if (k === 119 || k === 122) return "cloud";
        if ([200, 386, 389, 392, 395].indexOf(k) !== -1) return "thunder";
        if ([143, 149, 248, 260].indexOf(k) !== -1) return "fog";
        if ((k >= 179 && k <= 230) || (k >= 317 && k <= 338) || (k >= 350 && k <= 377)) return "snow";
        return "rain";
    }
    function weatherGlyph(code) {
        switch (weatherKind(code)) {
            case "sun": return "󰖙";
            case "partly": return "󰖕";
            case "cloud": return "󰖐";
            case "thunder": return "󰖓";
            case "fog": return "󰖑";
            case "snow": return "󰖘";
            case "rain": return "󰖗";
            default: return "󰖙";
        }
    }
    function weatherColor(code) {
        switch (weatherKind(code)) {
            case "sun": return c.amber;
            case "partly": return c.cyan;
            case "cloud": return c.dim;
            case "thunder": return c.magenta;
            case "fog": return c.dim;
            case "snow": return c.text;
            case "rain": return c.cyan;
            default: return c.faint;
        }
    }

    // ---------------- glass background ----------------
    Rectangle {
        anchors.fill: parent
        radius: 14
        color: c.panel
        opacity: 0.94
        border.width: 1
        border.color: c.border
    }
    Rectangle {
        x: 1; y: 1
        width: parent.width - 2
        height: 1
        color: "#ffffff"
        opacity: 0.06
    }
    // soft halo under the bar
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 12; rightMargin: 12; bottomMargin: -4 }
        height: 6
        radius: 3
        opacity: 0.30
        gradient: Gradient {
            GradientStop { position: 0; color: c.cyan }
            GradientStop { position: 0.5; color: c.purple }
            GradientStop { position: 1; color: c.magenta }
        }
    }
    // glowing accent line
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 12; rightMargin: 12 }
        height: 2
        radius: 1
        gradient: Gradient {
            GradientStop { position: 0; color: c.cyan }
            GradientStop { position: 0.5; color: c.purple }
            GradientStop { position: 1; color: c.magenta }
        }
        PropertyAnimation on opacity {
            from: 0.65; to: 1; duration: 2600
            easing.type: Easing.InOutSine
            loops: Animation.Infinite
            running: true
        }
    }
    // light pulse travelling along the neon rail
    Rectangle {
        id: railPulse
        y: bar.height - 2
        width: 140
        height: 2
        radius: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: "#d6fdff" }
            GradientStop { position: 1.0; color: "transparent" }
        }
        opacity: 0.9
        SequentialAnimation {
            running: true
            loops: Animation.Infinite
            NumberAnimation {
                target: railPulse; property: "x"
                from: 12; to: bar.width - 152
                duration: 3600; easing.type: Easing.InOutCubic
            }
            PauseAnimation { duration: 1600 }
        }
    }

    Item {
        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }

        // ================= LEFT: logo + workspaces =================
        Row {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            spacing: 10

            Item {
                width: 18; height: 18
                y: Math.round((parent.height - height) / 2)
                Rectangle {
                    width: 11; height: 11; radius: 3
                    anchors.centerIn: parent
                    rotation: 45
                    color: c.cyan
                    opacity: 0.22
                }
                Rectangle {
                    width: 5; height: 5; radius: 1.5
                    anchors.centerIn: parent
                    rotation: 45
                    color: c.cyan
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (bar.shell) bar.shell.openLauncher()
                }
            }

            Text {
                y: Math.round((parent.height - height) / 2)
                text: "NEON"
                font.family: c.font
                font.pixelSize: 14
                font.bold: true
                font.letterSpacing: 3
                color: c.cyan
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (bar.shell) bar.shell.openLauncher()
                }
            }

            Rectangle {
                width: 1; height: 18
                color: c.border
                y: Math.round((parent.height - height) / 2)
            }

            Row {
                y: Math.round((parent.height - height) / 2)
                spacing: 3
                Repeater {
                    model: bar.wsIds
                    delegate: Item {
                        id: wsPill
                        required property int index
                        property int wsId: index + 1
                        property bool active: bar.currentWs === wsId
                        property bool occupied: bar.wsOccupied(wsId)
                        property bool hovered: false

                        width: 21; height: 26

                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            color: wsPill.active ? c.cyan : c.card
                            opacity: wsPill.active ? 0.16 : (wsPill.hovered ? 0.8 : 0)
                            border.width: wsPill.active ? 1 : 0
                            border.color: c.cyan
                            Behavior on opacity { NumberAnimation { duration: 120 } }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: wsPill.wsId
                            font.family: c.font
                            font.pixelSize: 10
                            font.bold: wsPill.active
                            color: wsPill.active ? c.cyan : (wsPill.occupied ? c.text : c.faint)
                        }
                        Rectangle {
                            visible: wsPill.occupied && !wsPill.active
                            width: 3; height: 3; radius: 1.5
                            color: c.magenta
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 3
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: wsPill.hovered = true
                            onExited: wsPill.hovered = false
                            onClicked: bar.focusWs(wsPill.wsId)
                        }
                    }
                }
            }
        }

        // ================= CENTER: Now Playing pill (truly centered) =================
        Item {
            id: mediaPill
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: 430
            height: 34

            property bool pulse: false
            Timer {
                interval: 560
                repeat: true
                running: np !== null && np.isPlaying
                onTriggered: mediaPill.pulse = !mediaPill.pulse
            }
            // gradient ring that breathes while a track is playing
            Rectangle {
                anchors.fill: parent
                anchors.margins: -1
                radius: 11
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: c.cyan }
                    GradientStop { position: 0.5; color: c.purple }
                    GradientStop { position: 1; color: c.magenta }
                }
                opacity: (np && np.isPlaying) ? ((np && mediaPill.pulse) ? 0.95 : 0.4) : 0.18
                Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.InOutSine } }
            }

            Rectangle {
                anchors.fill: parent
                radius: 10
                color: c.card
                opacity: 0.92
                border.width: 1
                border.color: (np && np.hasPlayer) ? c.purple : c.border
            }
            // playing accent on the left edge
            Rectangle {
                visible: np && np.isPlaying
                anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 1 }
                width: 2; height: 16; radius: 1
                color: c.lime
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (bar.shell) bar.shell.toggleMedia()
            }

            RowLayout {
                anchors { fill: parent; leftMargin: 7; rightMargin: 8 }
                spacing: 8

                // album art
                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    Layout.alignment: Qt.AlignVCenter
                    radius: 6
                    color: c.panel
                    border.width: 1
                    border.color: (np && np.hasPlayer) ? c.purple : c.border
                    clip: true
                    Image {
                        anchors.fill: parent
                        source: (np && np.artUrl) ? np.artUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: (np && np.artUrl !== "")
                    }
                    Text {
                        anchors.centerIn: parent
                        text: "♪"
                        font.pixelSize: 12
                        color: c.magenta
                        visible: !(np && np.artUrl !== "")
                    }
                }

                // track info
                Column {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0
                    Text {
                        width: parent.width
                        text: (np && np.title) ? np.title : "NO TRACK DETECTED"
                        font.family: c.fontUi
                        font.pixelSize: 11
                        font.bold: true
                        color: (np && np.title) ? c.text : c.dim
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: (np && np.artist) ? np.artist : "等待 MPRIS 播放器 · 点击展开媒体面板"
                        font.family: c.fontUi
                        font.pixelSize: 9
                        color: c.dim
                        elide: Text.ElideRight
                    }
                }

                // live cava spectrum
                Row {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2
                    Repeater {
                        model: np ? np.bars.length : 0
                        delegate: Rectangle {
                            required property int index
                            width: 3
                            height: 3 + bar.barVal(index) * 17
                            radius: 1.5
                            y: Math.round((parent.height - height) / 2)
                            color: c.spectrum(bar.barVal(index))
                            Behavior on height { NumberAnimation { duration: 90 } }
                        }
                    }
                }

                // state pill
                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    width: 56; height: 18
                    radius: 9
                    color: (np && np.isPlaying) ? c.lime : c.panel
                    opacity: (np && np.isPlaying) ? 0.14 : 1
                    border.width: 1
                    border.color: (np && np.isPlaying) ? c.lime : c.border
                    Text {
                        anchors.centerIn: parent
                        text: np ? np.stateLabel : "NO SIGNAL"
                        font.family: c.font
                        font.pixelSize: 7
                        font.bold: true
                        color: (np && np.isPlaying) ? c.lime : c.dim
                    }
                }
            }
        }

        // ================= RIGHT: telemetry + network + bell + clock =================
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 11

            // telemetry chips
            Row {
                y: Math.round((parent.height - height) / 2)
                spacing: 10
                Repeater {
                    model: [
                        { ic: "󰻠", label: "CPU", val: Math.round(bar.shell ? bar.shell.cpu : 0), unit: "%", col: c.cyan, act: "" },
                        { ic: "󰍛", label: "MEM", val: Math.round(bar.shell ? bar.shell.mem : 0), unit: "%", col: c.purple, act: "" },
                        { ic: (bar.shell && bar.shell.muted) ? "󰝟" : "󰕾", label: "VOL", val: Math.round(bar.shell ? bar.shell.vol : 0), unit: "%", col: (bar.shell && bar.shell.muted) ? c.faint : c.magenta, act: "mute" }
                    ]
                    delegate: Row {
                        y: Math.round((parent.height - height) / 2)
                        spacing: 3
                        Text {
                            y: Math.round((parent.height - height) / 2)
                            text: modelData.ic
                            font.family: c.font
                            font.pixelSize: 12
                            color: modelData.col
                        }
                        Text {
                            y: Math.round((parent.height - height) / 2)
                            text: modelData.label
                            font.family: c.font
                            font.pixelSize: 8
                            color: c.dim
                        }
                        Text {
                            y: Math.round((parent.height - height) / 2)
                            text: modelData.val + modelData.unit
                            font.family: c.font
                            font.pixelSize: 11
                            font.bold: true
                            color: modelData.col
                            MouseArea {
                                anchors.fill: parent
                                enabled: modelData.act === "mute"
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: if (modelData.act === "mute" && bar.shell) bar.shell.runOsd(["vol", "mute"])
                            }
                        }
                    }
                }
            }

            // weather chip
            Item {
                y: Math.round((parent.height - height) / 2)
                width: weatherRow.width
                height: 20
                Row {
                    id: weatherRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Item {
                        width: 14; height: 18
                        Text {
                            anchors.centerIn: parent
                            text: bar.weatherGlyph(bar.shell ? bar.shell.weatherCode : 0)
                            font.family: c.font
                            font.pixelSize: 14
                            color: bar.weatherColor(bar.shell ? bar.shell.weatherCode : 0)
                            opacity: (bar.shell && bar.shell.weatherLoading) ? 0.45 : 1
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: bar.shell ? (bar.shell.weatherOk ? bar.shell.weatherTemp + "°C" : "--°") : "--°"
                        font.family: c.font
                        font.pixelSize: 10
                        font.bold: bar.shell && bar.shell.weatherOk
                        color: (bar.shell && bar.shell.weatherOk) ? c.text : c.faint
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (bar.shell) bar.shell.fetchWeather(true)
                }
            }

            // update hint
            Item {
                visible: bar.shell && (bar.shell.updateCount > 0 || bar.shell.updatesLoading)
                y: Math.round((parent.height - height) / 2)
                width: updRow.width
                height: 20
                Row {
                    id: updRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰏗"
                        font.family: c.font
                        font.pixelSize: 13
                        color: (bar.shell && bar.shell.updateCount > 0) ? c.amber : c.faint
                        opacity: (bar.shell && bar.shell.updatesLoading) ? 0.45 : 1
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: bar.shell && bar.shell.updateCount > 0
                        text: bar.shell ? String(bar.shell.updateCount) : ""
                        font.family: c.font
                        font.pixelSize: 10
                        font.bold: true
                        color: c.amber
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (bar.shell) bar.shell.fetchUpdates(true)
                }
            }

            Rectangle { width: 1; height: 18; color: c.border; y: Math.round((parent.height - height) / 2) }

            // network (click opens the system panel)
            Item {
                y: Math.round((parent.height - height) / 2)
                width: netRow.width
                height: 20
                Row {
                    id: netRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Text {
                        y: Math.round((parent.height - height) / 2)
                        text: !(bar.shell && bar.shell.netUp) ? "󰖪"
                            : (bar.shell.netType === "wifi" ? "󰖩" : (bar.shell.netType === "ethernet" ? "󰈀" : "󰖟"))
                        font.family: c.font
                        font.pixelSize: 14
                        color: (bar.shell && bar.shell.netUp) ? c.lime : c.faint
                    }
                    Text {
                        y: Math.round((parent.height - height) / 2)
                        visible: bar.shell && bar.shell.netUp && bar.shell.netName !== ""
                        text: bar.shell ? bar.shell.netName : ""
                        font.family: c.font
                        font.pixelSize: 9
                        color: c.dim
                        width: Math.min(implicitWidth, 88)
                        elide: Text.ElideRight
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (bar.shell) bar.shell.toggleSys()
                }
            }

            Rectangle { width: 1; height: 18; color: c.border; y: Math.round((parent.height - height) / 2) }

            // input method (fcitx5)
            Item {
                visible: bar.shell && bar.shell.imeState > 0
                width: 26; height: 22
                y: Math.round((parent.height - height) / 2)
                property bool on: bar.shell ? bar.shell.imeOn : false
                property bool hovered: false

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: parent.on ? c.cyan : c.card
                    opacity: parent.on ? (parent.hovered ? 0.30 : 0.16) : (parent.hovered ? 0.9 : 0.7)
                    border.width: 1
                    border.color: parent.on ? c.cyan : c.border
                    Behavior on opacity { NumberAnimation { duration: 110 } }
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.on ? "中" : "英"
                    font.family: c.fontUi
                    font.pixelSize: 11
                    font.bold: true
                    color: parent.on ? c.cyan : c.dim
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: parent.hovered = true
                    onExited: parent.hovered = false
                    onClicked: (mouse) => {
                        if (!bar.shell) return;
                        if (mouse.button === Qt.RightButton) bar.shell.imeConfig();
                        else bar.shell.imeToggle();
                    }
                }
            }

            // notification bell
            Item {
                width: 22; height: 24
                y: Math.round((parent.height - height) / 2)
                Text {
                    anchors.centerIn: parent
                    text: "󰂚"
                    font.family: c.font
                    font.pixelSize: 15
                    color: (bar.shell && bar.shell.notifCount > 0) ? c.amber : c.dim
                }
                Rectangle {
                    visible: bar.shell && bar.shell.notifCount > 0
                    width: 13; height: 13; radius: 6.5
                    color: c.magenta
                    anchors { right: parent.right; top: parent.top; rightMargin: -3; topMargin: -1 }
                    Text {
                        anchors.centerIn: parent
                        text: bar.shell ? (bar.shell.notifCount > 9 ? "9+" : String(bar.shell.notifCount)) : ""
                        font.family: c.font
                        font.pixelSize: 7
                        font.bold: true
                        color: c.bg
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (bar.shell) bar.shell.toggleCc()
                }
            }

            // clock
            Item {
                width: 62; height: 30
                y: Math.round((parent.height - height) / 2)
                property date now: new Date()
                Column {
                    anchors.centerIn: parent
                    spacing: 0
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatTime(clockItem.now, "HH:mm")
                        font.family: c.font
                        font.pixelSize: 15
                        font.bold: true
                        color: c.text
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatDate(clockItem.now, "MM-dd ddd")
                        font.family: c.font
                        font.pixelSize: 8
                        color: c.dim
                    }
                }
                id: clockItem
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (bar.shell) bar.shell.toggleCc()
                }
                Timer {
                    interval: 1000
                    repeat: true
                    running: true
                    onTriggered: clockItem.now = new Date()
                }
            }
        }
    }
}
