import QtQuick
import QtQuick.Layouts
import Quickshell

/**
 * Osd — bottom-center overlay shown for volume / microphone changes.
 */
PanelWindow {
    id: osd
    anchors { bottom: true; left: true }
    property int screenW: Quickshell.screens.length > 0 ? Quickshell.screens[0].width : 1920
    property int osdW: 300
    margins {
        bottom: 92
        left: Math.round((osd.screenW - osd.osdW) / 2)
    }
    implicitWidth: osdW
    implicitHeight: 58
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: false
    visible: shell ? shell.osdVisible : false
    color: "transparent"

    property var shell: null

    Theme { id: c }

    readonly property bool isMic: shell && shell.osdKind === "mic"
    readonly property bool muted: shell ? shell.osdMuted : false
    readonly property real value: shell ? Math.max(0, Math.min(1, shell.osdValue)) : 0
    readonly property color accent: muted ? c.magenta : (isMic ? c.lime : c.cyan)

    Connections {
        target: osd.shell
        function onOsdSeqChanged() { pop.restart(); }
    }
    ParallelAnimation {
        id: pop
        NumberAnimation { target: card; property: "scale"; from: 0.92; to: 1; duration: 130; easing.type: Easing.OutCubic }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 16
        color: c.panel
        opacity: 0.97
        border.width: 1
        border.color: osd.accent
    }
    // subtle top highlight
    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 18; rightMargin: 18 }
        height: 1
        color: "#ffffff"
        opacity: 0.07
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 14 }
        spacing: 10

        // icon tile
        Rectangle {
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            Layout.alignment: Qt.AlignVCenter
            radius: 10
            color: c.card
            border.width: 1
            border.color: osd.accent
            Text {
                anchors.centerIn: parent
                text: {
                    if (osd.isMic) return osd.muted ? "󰍭" : "󰍬";
                    return osd.muted ? "󰝟" : "󰕾";
                }
                font.family: c.font
                font.pixelSize: 16
                color: osd.accent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 5

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: osd.isMic ? "MICROPHONE" : "VOLUME"
                    font.family: c.font
                    font.pixelSize: 9
                    font.bold: true
                    font.letterSpacing: 1.5
                    color: c.dim
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: {
                        if (osd.isMic) return osd.muted ? "MUTED" : "ON";
                        return osd.muted ? "MUTED" : Math.round(osd.value * 100) + "%";
                    }
                    font.family: c.font
                    font.pixelSize: 11
                    font.bold: true
                    color: osd.accent
                }
            }

            // level bar
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 6
                radius: 3
                color: c.card

                Rectangle {
                    height: parent.height
                    radius: 3
                    width: {
                        if (osd.isMic) return osd.muted ? parent.width : parent.width;
                        return osd.muted ? parent.width * 0.0 : Math.max(0.04, osd.value) * parent.width;
                    }
                    opacity: (osd.isMic && osd.muted) ? 0.25 : 1
                    color: osd.accent
                    Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
}
