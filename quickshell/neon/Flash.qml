import QtQuick
import Quickshell
import Quickshell.Wayland

/**
 * Flash — one-shot camera-flash feedback played after a screenshot.
 * Rendered on the Overlay layer so it stays visible even when a fullscreen
 * window is focused, and click-through / focusless so it never steals input.
 * The surface stays mapped but fully transparent when idle (opacity 0 on every
 * element), so the ~400 ms animation can start on the very first frame.
 */
PanelWindow {
    id: flash
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    focusable: false
    color: "transparent"
    // empty input region: every click passes straight through
    mask: Region { width: 0; height: 0 }
    visible: true

    Theme { id: c }

    function fire() {
        seq.restart();
    }

    // soft white veil over the whole output
    Rectangle {
        id: veil
        anchors.fill: parent
        color: "#eafcff"
        opacity: 0
    }

    // thin neon frame hugging the screen edge
    Rectangle {
        id: frame
        anchors.fill: parent
        anchors.margins: 4
        radius: 6
        color: "transparent"
        border.width: 2
        border.color: c.cyan
        opacity: 0
    }

    // centered caption with the same RGB-split attitude as the workspace HUD
    Item {
        id: cap
        anchors.centerIn: parent
        width: capMain.width + 40
        height: capMain.height
        opacity: 0

        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 3
            text: "// CAPTURED"
            font.family: c.font
            font.pixelSize: 22
            font.bold: true
            font.letterSpacing: 10
            color: c.magenta
            opacity: 0.7
        }
        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -3
            text: "// CAPTURED"
            font.family: c.font
            font.pixelSize: 22
            font.bold: true
            font.letterSpacing: 10
            color: c.cyan
            opacity: 0.7
        }
        Text {
            id: capMain
            anchors.centerIn: parent
            text: "// CAPTURED"
            font.family: c.font
            font.pixelSize: 22
            font.bold: true
            font.letterSpacing: 10
            color: "#f4fdff"
        }
    }

    ParallelAnimation {
        id: seq

        // veil: instant flash-in, smooth decay
        SequentialAnimation {
            NumberAnimation { target: veil; property: "opacity"; from: 0; to: 0.34; duration: 55; easing.type: Easing.OutQuad }
            NumberAnimation { target: veil; property: "opacity"; to: 0; duration: 320; easing.type: Easing.InQuad }
        }

        // neon frame pulse
        SequentialAnimation {
            NumberAnimation { target: frame; property: "opacity"; from: 0; to: 1; duration: 55; easing.type: Easing.OutQuad }
            NumberAnimation { target: frame; property: "opacity"; to: 0; duration: 320; easing.type: Easing.InQuad }
        }

        // caption: tiny scale-settle + fade
        SequentialAnimation {
            NumberAnimation { target: cap; property: "opacity"; from: 0; to: 1; duration: 70; easing.type: Easing.OutCubic }
            PauseAnimation { duration: 90 }
            NumberAnimation { target: cap; property: "opacity"; to: 0; duration: 200; easing.type: Easing.InCubic }
        }
        NumberAnimation { target: cap; property: "scale"; from: 0.94; to: 1.0; duration: 180; easing.type: Easing.OutCubic }
    }
}
