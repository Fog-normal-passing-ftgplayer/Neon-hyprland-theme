import QtQuick
import Quickshell

/**
 * ControlCenter — quick controls, actions and recent notifications.
 * Opened from the bar clock / bell or SUPER + K.
 */
PanelWindow {
    id: cc
    anchors { top: true; right: true }
    margins { top: 2; right: 12 }
    implicitWidth: 384
    implicitHeight: content.implicitHeight + 32
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: true
    visible: shell ? shell.ccExpanded : false
    color: "transparent"

    property var shell: null
    property var np: null
    property real volDrag: -1

    Theme { id: c }

    function volFrac() {
        if (volDrag >= 0) return volDrag;
        return shell ? Math.max(0, Math.min(1, shell.vol / 100)) : 0;
    }
    function beginVol(mx, w) { volDrag = Math.max(0, Math.min(1, mx / w)); }
    function moveVol(mx, w) { if (volDrag >= 0) volDrag = Math.max(0, Math.min(1, mx / w)); }
    function endVol() {
        if (volDrag >= 0 && shell) {
            shell.runOsd(["vol", "set", String(Math.round(volDrag * 100))]);
        }
        volDrag = -1;
    }

    Shortcut {
        sequence: "Escape"
        onActivated: if (cc.shell) cc.shell.ccExpanded = false
    }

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
                text: "CONTROL CENTER"
                font.family: c.font
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 2
                color: c.cyan
            }
            Rectangle {
                width: 22; height: 22; radius: 7
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                color: ccClose.containsMouse ? c.card : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }
                Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 11; color: c.dim }
                MouseArea {
                    id: ccClose; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (cc.shell) cc.shell.ccExpanded = false
                }
            }
        }

        Item { height: 14; width: 1 }

        // ---------------- Audio ----------------
        Text {
            text: "AUDIO"
            font.family: c.font
            font.pixelSize: 8
            font.bold: true
            font.letterSpacing: 2
            color: c.dim
        }
        Item { height: 8; width: 1 }

        // Volume slider
        Column {
            width: parent.width
            spacing: 6
            Row {
                width: parent.width
                height: 16
                Text {
                    y: Math.round((parent.height - height) / 2)
                    text: (cc.shell && cc.shell.muted) ? "󰝟" : "󰕾"
                    font.family: c.font
                    font.pixelSize: 13
                    color: (cc.shell && cc.shell.muted) ? c.faint : c.cyan
                }
                Item { width: 6; height: 1 }
                Text {
                    y: Math.round((parent.height - height) / 2)
                    text: "VOLUME"
                    font.family: c.font
                    font.pixelSize: 9
                    color: c.dim
                }
                Item { width: parent.width - 196; height: 1 }
                Text {
                    y: Math.round((parent.height - height) / 2)
                    text: (cc.shell && cc.shell.muted) ? "MUTED" : Math.round(cc.volFrac() * 100) + "%"
                    font.family: c.font
                    font.pixelSize: 11
                    font.bold: true
                    color: (cc.shell && cc.shell.muted) ? c.magenta : c.cyan
                }
            }
            Item {
                width: parent.width
                height: 16
                Rectangle {
                    y: Math.round((parent.height - height) / 2)
                    width: parent.width; height: 6; radius: 3
                    color: c.card
                }
                Rectangle {
                    y: Math.round((parent.height - height) / 2)
                    height: 6; radius: 3
                    width: Math.max(0, Math.min(1, cc.volFrac())) * parent.width
                    color: (cc.shell && cc.shell.muted) ? c.magenta : c.cyan
                    opacity: (cc.shell && cc.shell.muted) ? 0.35 : 1
                    Behavior on width { enabled: cc.volDrag < 0; NumberAnimation { duration: 140 } }
                }
                Rectangle {
                    width: 12; height: 12; radius: 6
                    color: c.text
                    y: Math.round((parent.height - height) / 2)
                    x: Math.max(0, Math.min(1, cc.volFrac())) * (parent.width - 12)
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (mouse) => cc.beginVol(mouse.x, width)
                    onPositionChanged: (mouse) => { if (pressed) cc.moveVol(mouse.x, width); }
                    onReleased: cc.endVol()
                    onCanceled: cc.volDrag = -1
                }
            }
        }

        Item { height: 10; width: 1 }

        // Microphone toggle
        Rectangle {
            width: parent.width
            height: 42
            radius: 10
            color: c.card
            border.width: 1
            border.color: (cc.shell && cc.shell.micMuted) ? c.magenta : c.border
            Row {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                spacing: 9
                Text {
                    y: Math.round((parent.height - height) / 2)
                    text: (cc.shell && cc.shell.micMuted) ? "󰍭" : "󰍬"
                    font.family: c.font
                    font.pixelSize: 15
                    color: (cc.shell && cc.shell.micMuted) ? c.magenta : c.lime
                }
                Column {
                    y: Math.round((parent.height - height) / 2)
                    spacing: 1
                    Text {
                        text: "MICROPHONE"
                        font.family: c.font
                        font.pixelSize: 9
                        color: c.dim
                    }
                    Text {
                        text: (cc.shell && cc.shell.micMuted) ? "MUTED" : "ACTIVE"
                        font.family: c.font
                        font.pixelSize: 9
                        font.bold: true
                        color: (cc.shell && cc.shell.micMuted) ? c.magenta : c.lime
                    }
                }
                Item { width: parent.width - 190; height: 1 }
                // toggle pill
                Rectangle {
                    y: Math.round((parent.height - height) / 2)
                    width: 38; height: 20; radius: 10
                    color: (cc.shell && cc.shell.micMuted) ? c.magenta : c.lime
                    opacity: 0.22
                    border.width: 1
                    border.color: (cc.shell && cc.shell.micMuted) ? c.magenta : c.lime
                    Rectangle {
                        width: 14; height: 14; radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        x: (cc.shell && cc.shell.micMuted) ? 4 : 20
                        color: (cc.shell && cc.shell.micMuted) ? c.magenta : c.lime
                        Behavior on x { NumberAnimation { duration: 120 } }
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (cc.shell) cc.shell.runOsd(["mic", "toggle"])
            }
        }

        Item { height: 14; width: 1 }

        // ---------------- Quick actions ----------------
        Text {
            text: "QUICK ACTIONS"
            font.family: c.font
            font.pixelSize: 8
            font.bold: true
            font.letterSpacing: 2
            color: c.dim
        }
        Item { height: 8; width: 1 }

        Row {
            width: parent.width
            spacing: 8
            Repeater {
                model: [
                    { glyph: "⛶", label: "截图", act: "shot" },
                    { glyph: "▤", label: "剪贴板", act: "clip" },
                    { glyph: "☺", label: "表情", act: "emoji" },
                    { glyph: "⏻", label: "电源", act: "session" }
                ]
                delegate: Rectangle {
                    width: (content.width - 24) / 4
                    height: 54
                    radius: 10
                    color: tileArea.containsMouse ? c.card : "transparent"
                    border.width: 1
                    border.color: tileArea.containsMouse ? c.cyan : c.border
                    Behavior on color { ColorAnimation { duration: 100 } }
                    Column {
                        anchors.centerIn: parent
                        spacing: 4
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.glyph
                            font.family: c.font
                            font.pixelSize: 17
                            color: tileArea.containsMouse ? c.cyan : c.text
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            font.family: c.font
                            font.pixelSize: 9
                            color: c.dim
                        }
                    }
                    MouseArea {
                        id: tileArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!cc.shell) return;
                            if (modelData.act === "shot") cc.shell.runScript("neon-shot.sh", ["full"]);
                            else if (modelData.act === "clip") cc.shell.runScript("neon-clip.sh");
                            else if (modelData.act === "emoji") cc.shell.runScript("neon-emoji.sh");
                            else if (modelData.act === "session") cc.shell.toggleSession();
                        }
                    }
                }
            }
        }

        Item { height: 14; width: 1 }

        // ---------------- Notifications ----------------
        Row {
            width: parent.width
            height: 16
            Text {
                y: Math.round((parent.height - height) / 2)
                text: "NOTIFICATIONS"
                font.family: c.font
                font.pixelSize: 8
                font.bold: true
                font.letterSpacing: 2
                color: c.dim
            }
            Item { width: parent.width - 150; height: 1 }
            Text {
                y: Math.round((parent.height - height) / 2)
                visible: cc.shell && cc.shell.history.length > 0
                text: "CLEAR ALL"
                font.family: c.font
                font.pixelSize: 8
                font.bold: true
                color: clearArea.containsMouse ? c.magenta : c.dim
                MouseArea {
                    id: clearArea; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (cc.shell) cc.shell.dismissAllNotifs()
                }
            }
        }
        Item { height: 8; width: 1 }

        // empty state
        Rectangle {
            visible: !cc.shell || cc.shell.history.length === 0
            width: parent.width
            height: 44
            radius: 10
            color: c.card
            border.width: 1
            border.color: c.border
            Text {
                anchors.centerIn: parent
                text: "NO NOTIFICATIONS"
                font.family: c.font
                font.pixelSize: 9
                color: c.faint
                font.letterSpacing: 1
            }
        }

        // recent 3 notifications
        Column {
            width: parent.width
            spacing: 6
            visible: cc.shell && cc.shell.history.length > 0
            Repeater {
                model: (cc.shell && cc.shell.history) ? cc.shell.history.slice(0, 3) : []
                delegate: Rectangle {
                    width: content.width
                    height: 52
                    radius: 10
                    color: c.card
                    border.width: 1
                    border.color: c.border
                    Rectangle {
                        width: 2
                        height: parent.height - 16
                        radius: 1
                        anchors { left: parent.left; leftMargin: 1; verticalCenter: parent.verticalCenter }
                        color: (modelData && modelData.urgency === 2) ? c.magenta : c.cyan
                    }
                    Column {
                        anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 28; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        Text {
                            width: parent.width
                            text: (modelData && modelData.summary) ? modelData.summary : ((modelData && modelData.appName) ? modelData.appName : "通知")
                            font.family: c.fontUi
                            font.pixelSize: 11
                            font.bold: true
                            color: c.text
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: (modelData && modelData.body) ? modelData.body : ((modelData && modelData.appName) ? modelData.appName : "")
                            font.family: c.fontUi
                            font.pixelSize: 9
                            color: c.dim
                            elide: Text.ElideRight
                        }
                    }
                    Rectangle {
                        width: 20; height: 20; radius: 6
                        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        color: nClose.containsMouse ? c.panel : "transparent"
                        Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 9; color: c.dim }
                        MouseArea {
                            id: nClose; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (cc.shell && modelData) cc.shell.dismissNotif(modelData)
                        }
                    }
                }
            }
            Text {
                visible: cc.shell && cc.shell.history.length > 3
                text: "+" + (cc.shell ? (cc.shell.history.length - 3) : 0) + " MORE IN HISTORY"
                font.family: c.font
                font.pixelSize: 8
                color: c.faint
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }
}
