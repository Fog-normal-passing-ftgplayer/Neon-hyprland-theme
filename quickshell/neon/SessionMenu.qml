import QtQuick
import Quickshell

/**
 * SessionMenu — power / session actions. Opened via CTRL + ALT + Delete
 * or the Control Center "电源" tile. Lock tile launches neon-lock.sh (hyprlock).
 */
PanelWindow {
    id: sMenu
    anchors { top: true; left: true }
    property int screenW: Quickshell.screens.length > 0 ? Quickshell.screens[0].width : 1920
    property int screenH: Quickshell.screens.length > 0 ? Quickshell.screens[0].height : 1080
    readonly property int winW: 420
    readonly property int winH: 304
    margins {
        top: Math.round((sMenu.screenH - sMenu.winH) / 2) - 40
        left: Math.round((sMenu.screenW - sMenu.winW) / 2)
    }
    implicitWidth: winW
    implicitHeight: winH
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: true
    visible: shell ? shell.sessionExpanded : false
    color: "transparent"

    property var shell: null
    property string confirmAct: ""

    Theme { id: c }

    function trigger(act) {
        if (confirmAct === act) {
            confirmAct = "";
            run(act);
            return;
        }
        if (act === "suspend" || act === "lock" || act === "cancel") {
            run(act);
            return;
        }
        confirmAct = act;
        confirmTimer.restart();
    }
    function run(act) {
        if (shell) shell.sessionExpanded = false;
        confirmAct = "";
        if (act === "lock") { if (shell) shell.runScript("neon-lock.sh"); }
        else if (act === "suspend") Quickshell.execDetached(["systemctl", "suspend-then-hibernate"]);
        else if (act === "logout") Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exit()"]);
        else if (act === "reboot") Quickshell.execDetached(["systemctl", "reboot"]);
        else if (act === "shutdown") Quickshell.execDetached(["systemctl", "poweroff"]);
    }

    Timer {
        id: confirmTimer
        interval: 2600
        onTriggered: sMenu.confirmAct = ""
    }

    Shortcut {
        sequence: "Escape"
        onActivated: if (sMenu.shell) sMenu.shell.sessionExpanded = false
    }

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: c.panel
        opacity: 0.98
        border.width: 1
        border.color: c.magenta
    }
    Rectangle {
        anchors { fill: parent; margins: -1 }
        radius: 21
        color: "transparent"
        border.width: 1
        border.color: c.purple
        opacity: 0.25
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 22; rightMargin: 22 }
        height: 2
        radius: 1
        gradient: Gradient {
            GradientStop { position: 0; color: c.cyan }
            GradientStop { position: 1; color: c.magenta }
        }
    }

    Column {
        anchors { fill: parent; margins: 20 }
        spacing: 0

        // Header
        Item {
            width: parent.width
            height: 30
            Column {
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                spacing: 1
                Text {
                    text: "SESSION"
                    font.family: c.font
                    font.pixelSize: 12
                    font.bold: true
                    font.letterSpacing: 2
                    color: c.cyan
                }
                Text {
                    text: sMenu.confirmAct !== "" ? "再次点击以确认执行" : "选择要执行的操作"
                    font.family: c.fontUi
                    font.pixelSize: 9
                    color: sMenu.confirmAct !== "" ? c.magenta : c.dim
                }
            }
            Rectangle {
                width: 22; height: 22; radius: 7
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                color: sClose.containsMouse ? c.card : "transparent"
                Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 11; color: c.dim }
                MouseArea {
                    id: sClose; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (sMenu.shell) sMenu.shell.sessionExpanded = false
                }
            }
        }

        Item { height: 14; width: 1 }

        // 3 x 2 action tiles
        Grid {
            width: parent.width
            columns: 3
            spacing: 10
            Repeater {
                model: [
                    { act: "lock",     glyph: "\uf023", label: "锁屏",   sub: "LOCK",           col: c.cyan },
                    { act: "logout",   glyph: "⎋", label: "注销",   sub: "LOGOUT",         col: c.purple },
                    { act: "suspend",  glyph: "☾", label: "睡眠",   sub: "SUSPEND",        col: c.lime },
                    { act: "reboot",   glyph: "⟳", label: "重启",   sub: "REBOOT",         col: c.amber },
                    { act: "shutdown", glyph: "⏻", label: "关机",   sub: "SHUTDOWN",       col: c.magenta },
                    { act: "cancel",   glyph: "✕", label: "返回",   sub: "CANCEL",         col: c.dim }
                ]
                delegate: Rectangle {
                    width: (sMenu.winW - 40 - 20) / 3
                    height: (sMenu.winH - 40 - 30 - 14 - 12 - 10 - 10) / 2
                    radius: 12
                    color: sMenu.confirmAct === modelData.act ? "#24102a" : (tileHover.hovered ? c.card : c.panelGlass)
                    border.width: 1
                    border.color: sMenu.confirmAct === modelData.act ? c.magenta : (tileHover.hovered ? modelData.col : c.border)
                    Behavior on color { ColorAnimation { duration: 110 } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 3
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.glyph
                            font.family: c.font
                            font.pixelSize: 20
                            color: sMenu.confirmAct === modelData.act ? c.magenta : modelData.col
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: sMenu.confirmAct === modelData.act ? "再次点击确认" : modelData.label
                            font.family: c.fontUi
                            font.pixelSize: 12
                            font.bold: true
                            color: sMenu.confirmAct === modelData.act ? c.magenta : c.text
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.sub
                            font.family: c.font
                            font.pixelSize: 8
                            font.letterSpacing: 1
                            color: sMenu.confirmAct === modelData.act ? c.magenta : c.dim
                        }
                    }
                    MouseArea {
                        id: tileHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sMenu.trigger(modelData.act)
                    }
                }
            }
        }

        Item { height: 12; width: 1 }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "锁屏 / 睡眠即时生效 · 其他操作需二次确认 · ESC 取消"
            font.family: c.font
            font.pixelSize: 8
            color: c.faint
        }
    }
}
