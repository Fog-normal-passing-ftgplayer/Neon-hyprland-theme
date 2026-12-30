import QtQuick
import Quickshell
import Quickshell.Wayland

/**
 * NotificationPopups — toast stack for incoming desktop notifications.
 * Acts as the session's notification daemon via NotificationServer in shell.qml.
 * Rendered on the Overlay layer so toasts (e.g. "screenshot saved") stay visible
 * above fullscreen windows/games.
 */
PanelWindow {
    id: popRoot
    anchors { top: true; right: true }
    margins { top: 2; right: 12 }
    implicitWidth: 352
    implicitHeight: Math.max(1, popCol.implicitHeight)
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    focusable: false
    visible: shell ? (shell.popups.length > 0 && !shell.ccExpanded) : false
    color: "transparent"

    property var shell: null

    Theme { id: c }

    Column {
        id: popCol
        x: 0
        y: 0
        width: parent.width
        spacing: 8

        Repeater {
            model: popRoot.shell ? popRoot.shell.popups : []

            delegate: Rectangle {
                id: toast
                width: popCol.width
                height: Math.max(66, bodyCol.implicitHeight + 24)
                radius: 12
                color: c.panel
                opacity: 0.98
                border.width: 1
                border.color: (modelData && modelData.urgency === 2) ? c.magenta : c.cyan
                clip: true

                readonly property int lifetime: (modelData && modelData.expireTimeout > 0) ? Math.min(modelData.expireTimeout, 8000) : 5000
                readonly property color accent: (modelData && modelData.urgency === 2) ? c.magenta : c.cyan

                Connections {
                    target: modelData
                    function onClosed() { if (popRoot.shell) popRoot.shell.removePopup(modelData); }
                }

                // left accent bar
                Rectangle {
                    width: 2
                    height: parent.height - 14
                    radius: 1
                    anchors { left: parent.left; leftMargin: 1; verticalCenter: parent.verticalCenter }
                    color: toast.accent
                }

                Row {
                    anchors { fill: parent; leftMargin: 12; rightMargin: 8; topMargin: 10; bottomMargin: 12 }
                    spacing: 10

                    Rectangle {
                        width: 34; height: 34; radius: 9
                        anchors.verticalCenter: parent.verticalCenter
                        color: c.card
                        border.width: 1
                        border.color: toast.accent
                        Text {
                            anchors.centerIn: parent
                            text: "󰂚"
                            font.family: c.font
                            font.pixelSize: 15
                            color: toast.accent
                        }
                    }

                    Column {
                        id: bodyCol
                        width: parent.width - 34 - 22 - 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: (modelData && modelData.appName) ? modelData.appName : "NOTIFICATION"
                            font.family: c.font
                            font.pixelSize: 8
                            font.letterSpacing: 1
                            color: c.dim
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: (modelData && modelData.summary) ? modelData.summary : ""
                            font.family: c.fontUi
                            font.pixelSize: 12
                            font.bold: true
                            color: c.text
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: (modelData && modelData.body) ? modelData.body : ""
                            font.family: c.fontUi
                            font.pixelSize: 10
                            color: c.dim
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                    }
                }

                // dismiss popup button
                Rectangle {
                    width: 20; height: 20; radius: 6
                    anchors { right: parent.right; top: parent.top; rightMargin: 6; topMargin: 6 }
                    color: popClose.containsMouse ? c.card : "transparent"
                    Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 9; color: c.dim }
                    MouseArea {
                        id: popClose; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (popRoot.shell) popRoot.shell.removePopup(modelData)
                    }
                }

                // auto-dismiss countdown line
                Rectangle {
                    height: 2
                    color: toast.accent
                    opacity: 0.7
                    anchors { left: parent.left; bottom: parent.bottom }
                    NumberAnimation on width {
                        from: popCol.width
                        to: 0
                        duration: toast.lifetime
                        running: true
                    }
                }

                Timer {
                    interval: toast.lifetime
                    running: true
                    onTriggered: if (popRoot.shell) popRoot.shell.removePopup(modelData)
                }
            }
        }
    }
}
