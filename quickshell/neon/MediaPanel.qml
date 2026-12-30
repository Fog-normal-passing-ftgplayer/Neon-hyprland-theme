import QtQuick
import Quickshell
import Quickshell.Services.Mpris

PanelWindow {
    id: media
    anchors { top: true; right: true }
    margins { top: 2; right: 12 }
    implicitWidth: 372
    implicitHeight: 474
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: true
    visible: shell ? shell.mediaExpanded : false
    color: "transparent"

    property var shell: null
    property var np: null

    Theme { id: c }

    Shortcut {
        sequence: "Escape"
        onActivated: if (media.shell) media.shell.mediaExpanded = false
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: c.panel
        opacity: 0.97
        border.width: 1
        border.color: c.purple
    }
    // outer soft glow
    Rectangle {
        anchors { fill: parent; margins: -1 }
        radius: 19
        color: "transparent"
        border.width: 1
        border.color: c.magenta
        opacity: 0.18
    }
    // neon top accent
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
        anchors { fill: parent; margins: 20 }
        spacing: 0

        // ---------------- Header ----------------
        Item {
            width: parent.width
            height: 22

            Text {
                id: mpTitle
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: "NOW PLAYING"
                font.family: c.font
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 2
                color: c.cyan
            }
            Rectangle {
                id: closeBtn
                width: 22; height: 22; radius: 7
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                color: closeArea.containsMouse ? c.card : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }
                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    font.pixelSize: 11
                    color: c.dim
                }
                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (media.shell) media.shell.mediaExpanded = false
                }
            }
            Text {
                anchors {
                    left: mpTitle.right; right: closeBtn.left
                    leftMargin: 10; rightMargin: 8
                    verticalCenter: parent.verticalCenter
                }
                horizontalAlignment: Text.AlignRight
                text: (np && np.identity) ? np.identity.toUpperCase() : "NO SOURCE"
                font.family: c.font
                font.pixelSize: 9
                color: c.dim
                elide: Text.ElideRight
            }
        }

        // ---------------- Album art ----------------
        Item {
            width: parent.width
            height: 178

            Rectangle {
                width: 158; height: 158; radius: 22
                anchors.centerIn: parent
                color: c.purple
                opacity: 0.12
            }
            Rectangle {
                width: 146; height: 146; radius: 16
                anchors.centerIn: parent
                color: c.card
                border.width: 1
                border.color: (np && np.isPlaying) ? c.magenta : c.border
            }
            Image {
                width: 146; height: 146
                anchors.centerIn: parent
                source: (np && np.artUrl) ? np.artUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: np && np.artUrl !== ""
            }
            Text {
                anchors.centerIn: parent
                text: "♫"
                font.pixelSize: 54
                color: c.magenta
                opacity: 0.85
                visible: !(np && np.artUrl !== "")
            }
            // playing badge on the cover corner
            Rectangle {
                visible: np && np.isPlaying
                width: 30; height: 22; radius: 11
                anchors { right: parent.horizontalCenter; rightMargin: 52; bottom: parent.verticalCenter; bottomMargin: 56 }
                color: c.bg
                border.width: 1
                border.color: c.lime
                Text {
                    anchors.centerIn: parent
                    text: "LIVE"
                    font.family: c.font
                    font.pixelSize: 7
                    font.bold: true
                    color: c.lime
                }
            }
        }

        // ---------------- Track info ----------------
        Column {
            width: parent.width
            spacing: 3

            Text {
                width: parent.width
                text: (np && np.title) ? np.title : "未识别到播放曲目"
                font.family: c.fontUi
                font.pixelSize: 16
                font.bold: true
                color: c.text
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: (np && np.artist) ? np.artist : "播放任意支持 MPRIS 的播放器即可自动识别"
                font.family: c.fontUi
                font.pixelSize: 12
                color: c.cyan
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: (np && np.album) ? np.album : " "
                font.family: c.fontUi
                font.pixelSize: 10
                color: c.dim
                elide: Text.ElideRight
            }
        }

        Item { height: 10; width: 1 }

        // ---------------- Spectrum (live cava) ----------------
        Row {
            width: parent.width
            height: 32
            spacing: 5
            anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: np ? np.bars.length : 0
                delegate: Rectangle {
                    required property int index
                    width: 22
                    height: 4 + (np ? (np.bars[index] || 0) : 0) * 28
                    radius: 3
                    y: Math.round((parent.height - height) / 2)
                    color: index % 3 === 0 ? c.magenta : (index % 3 === 1 ? c.purple : c.cyan)
                    opacity: (np && np.isPlaying) ? 0.95 : 0.35
                    Behavior on height { NumberAnimation { duration: 90 } }
                }
            }
        }

        Item { height: 10; width: 1 }

        // ---------------- Progress ----------------
        Column {
            width: parent.width
            spacing: 5

            Item {
                width: parent.width
                height: 14

                Rectangle {
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                    height: 4; radius: 2; color: c.card
                }
                Rectangle {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    height: 4; radius: 2
                    width: (np && np.length > 0) ? Math.min(1, np.position / np.length) * parent.width : 0
                    gradient: Gradient {
                        GradientStop { position: 0; color: c.cyan }
                        GradientStop { position: 1; color: c.magenta }
                    }
                    Behavior on width { NumberAnimation { duration: 200 } }
                }
                // knob
                Rectangle {
                    visible: np && np.length > 0
                    width: 8; height: 8; radius: 4
                    color: c.text
                    anchors.verticalCenter: parent.verticalCenter
                    x: (np && np.length > 0) ? Math.min(1, np.position / np.length) * (parent.width - 8) : 0
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { if (np) np.seekFraction(mouseX / width); }
                }
            }
            Row {
                width: parent.width
                Text {
                    text: np ? np.fmtTime(np.position) : "0:00"
                    font.family: c.font; font.pixelSize: 9; color: c.dim
                }
                Item { width: parent.width - 84; height: 1 }
                Text {
                    text: np ? np.fmtTime(np.length) : "0:00"
                    font.family: c.font; font.pixelSize: 9; color: c.dim
                }
            }
        }

        Item { height: 12; width: 1 }

        // ---------------- Transport controls ----------------
        Row {
            width: parent.width
            height: 42
            spacing: 10
            anchors.horizontalCenter: parent.horizontalCenter

            Rectangle {
                width: 42; height: 42; radius: 12
                color: prevArea.containsMouse ? c.card : "transparent"
                border.width: 1; border.color: c.border
                Behavior on color { ColorAnimation { duration: 100 } }
                Text { anchors.centerIn: parent; text: "⏮"; font.pixelSize: 15; color: c.text }
                MouseArea {
                    id: prevArea; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (np) np.previous()
                }
            }
            Rectangle {
                width: 96; height: 42; radius: 12
                color: (np && np.isPlaying) ? c.magenta : c.cyan
                opacity: (playArea.containsMouse || (np && np.isPlaying)) ? 1.0 : 0.88
                Behavior on opacity { NumberAnimation { duration: 100 } }
                Text {
                    anchors.centerIn: parent
                    text: (np && np.isPlaying) ? "⏸" : "▶"
                    font.pixelSize: 17
                    color: c.bg
                }
                MouseArea {
                    id: playArea; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (np) np.toggle()
                }
            }
            Rectangle {
                width: 42; height: 42; radius: 12
                color: nextArea.containsMouse ? c.card : "transparent"
                border.width: 1; border.color: c.border
                Behavior on color { ColorAnimation { duration: 100 } }
                Text { anchors.centerIn: parent; text: "⏭"; font.pixelSize: 15; color: c.text }
                MouseArea {
                    id: nextArea; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (np) np.next()
                }
            }
            Item { width: 1; height: 1 }
            Column {
                width: 102
                y: Math.round((parent.height - height) / 2)
                spacing: 6
                Text {
                    width: parent.width
                    text: "VOL " + (np ? Math.round((np.volume || 0) * 100) : 0) + "%"
                    font.family: c.font; font.pixelSize: 9; color: c.dim
                }
                Rectangle {
                    width: parent.width; height: 5; radius: 2.5; color: c.card
                    Rectangle {
                        width: Math.max(0, Math.min(1, (np ? np.volume : 0))) * parent.width
                        height: 5; radius: 2.5
                        gradient: Gradient {
                            GradientStop { position: 0; color: c.cyan }
                            GradientStop { position: 1; color: c.purple }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { if (np) np.setVolume(mouseX / width); }
                    }
                }
            }
        }

        Item { height: 10; width: 1 }

        Text {
            width: parent.width
            text: "MPRIS AUTO-DETECT  ·  点击进度条跳转  ·  ESC 关闭"
            font.family: c.font
            font.pixelSize: 8
            color: c.faint
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
