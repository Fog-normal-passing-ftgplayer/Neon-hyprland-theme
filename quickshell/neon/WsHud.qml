import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

/**
 * WsHud — fullscreen click-through overlay that flashes the workspace number
 * with an RGB-split neon glitch whenever the focused workspace changes.
 * The window is only mapped while the flash animation plays (≈1.2 s).
 */
PanelWindow {
    id: hud
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    focusable: false
    aboveWindows: true
    color: "transparent"
    // empty input region: every click passes straight through to the windows below
    mask: Region { width: 0; height: 0 }
    visible: hud.active

    Theme { id: c }

    property var shell: null
    property bool active: false
    property int shownWs: 1
    property int lastWs: 0

    readonly property int ws: (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id > 0)
                              ? Hyprland.focusedWorkspace.id : 0

    function label(n) { return n < 10 ? "0" + n : "" + n; }

    function flash(n) {
        if (n <= 0) return;
        shownWs = n;
        active = true;
        pop.restart();
    }

    onWsChanged: {
        if (ws <= 0) return;
        if (lastWs === 0) { lastWs = ws; shownWs = ws; return; }   // first value at startup: stay quiet
        if (ws !== lastWs) { lastWs = ws; flash(ws); }
    }
    Component.onCompleted: if (ws > 0) { lastWs = ws; shownWs = ws; }

    Item {
        id: root
        anchors.fill: parent
        opacity: 0
        scale: 0.84
        transformOrigin: Item.Center

        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -36
            spacing: 12

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "// WORKSPACE"
                font.family: c.font
                font.pixelSize: 13
                font.bold: true
                font.letterSpacing: 9
                color: c.cyan
            }

            // RGB-split glitch digits: magenta + cyan ghosts behind a white core
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: digitsMain.width
                height: digitsMain.height

                Text {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: 8
                    text: hud.label(hud.shownWs)
                    font.family: c.font
                    font.pixelSize: 196
                    font.bold: true
                    font.letterSpacing: -4
                    color: c.magenta
                    opacity: 0.82
                }
                Text {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: -8
                    text: hud.label(hud.shownWs)
                    font.family: c.font
                    font.pixelSize: 196
                    font.bold: true
                    font.letterSpacing: -4
                    color: c.cyan
                    opacity: 0.82
                }
                Text {
                    id: digitsMain
                    anchors.centerIn: parent
                    text: hud.label(hud.shownWs)
                    font.family: c.font
                    font.pixelSize: 196
                    font.bold: true
                    font.letterSpacing: -4
                    color: "#f4fdff"
                }
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 320; height: 3; radius: 1.5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: c.cyan }
                    GradientStop { position: 0.5; color: c.purple }
                    GradientStop { position: 1; color: c.magenta }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                Repeater {
                    model: 10
                    delegate: Rectangle {
                        required property int index
                        width: (index + 1) === hud.shownWs ? 28 : 9
                        height: 5; radius: 2.5
                        color: (index + 1) === hud.shownWs ? c.cyan : c.faint
                        opacity: (index + 1) === hud.shownWs ? 1 : 0.6
                        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }

    SequentialAnimation {
        id: pop
        ParallelAnimation {
            NumberAnimation { target: root; property: "opacity"; from: 0; to: 1; duration: 150; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "scale"; from: 0.84; to: 1.0; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
        }
        PauseAnimation { duration: 640 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "opacity"; to: 0; duration: 280; easing.type: Easing.InCubic }
            NumberAnimation { target: root; property: "scale"; to: 1.1; duration: 280; easing.type: Easing.InCubic }
        }
        ScriptAction { script: hud.active = false }
    }
}
