import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../shared"

// CaptureCard — the Tools tab's capture tile: a Screenshot / Recording switch
// over a big round button and its options. Screenshots and area / window
// recordings open the area picker, so the owner runs them after the drawer has
// closed (shotRequested, recordRequested); a running recording shows its time
// and the button stops it.

Tile {
    id: root

    property string mode:      "shot"     // or "rec"
    property string shotScope: "area"
    property string recScope:  "screen"

    signal shotRequested(string action, string scope)   // action: "" (toolbar) or "text"
    signal colourRequested()
    signal recordRequested(string scope)

    readonly property bool recording: Svc.ScreenRecorder.recording

    implicitHeight: content.implicitHeight + 32

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: 14

        // ── SWITCH ────────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true

            Rectangle {
                width:  2 * 128 + 8
                height: 40
                radius: 20
                color:  Theme.subtleFill

                Rectangle {
                    x: root.mode === "shot" ? 4 : 132
                    y: 4
                    width: 128; height: 32
                    radius: 16
                    color: Theme.accent
                    Behavior on x { SpringAnimation { spring: 4.5; damping: 0.4; epsilon: 0.2 } }
                }

                Row {
                    x: 4; y: 4
                    Repeater {
                        model: [{ id: "shot", label: "Screenshot", icon: "󰄀" },
                                { id: "rec",  label: "Recording",  icon: "󰕧" }]
                        delegate: Item {
                            required property var modelData
                            readonly property bool on: root.mode === modelData.id
                            width: 128; height: 32
                            Row {
                                anchors.centerIn: parent
                                spacing: 7
                                Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.icon; font.family: Theme.iconFont; font.pixelSize: 15; color: parent.parent.on ? Theme.fgOnAccent : Theme.fgMain }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.label; font.family: Theme.textFont; font.pixelSize: 13; font.weight: 800; color: parent.parent.on ? Theme.fgOnAccent : Theme.fgMain }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.mode = modelData.id }
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Text {
                text: root.mode === "shot" ? "Saved to Pictures/Screenshots" : "Saved to Videos/Screen Recordings"
                font.family: Theme.textFont; font.pixelSize: 12; color: Theme.fgMuted
            }
        }

        // ── PANE ──────────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 20

            // Big button
            Rectangle {
                readonly property bool stop: root.mode === "rec" && root.recording
                Layout.preferredWidth:  84
                Layout.preferredHeight: 84
                radius: 42
                color:  stop ? Theme.accentRed : Theme.accent
                Behavior on color { ColorAnimation { duration: 200 } }
                scale: bigMouse.pressed ? 0.93 : 1
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                Rectangle {   // ring while recording
                    anchors { fill: parent; margins: -8 }
                    radius: width / 2
                    color: "transparent"
                    border.width: 8
                    border.color: Qt.alpha(Theme.accentRed, 0.18)
                    visible: parent.stop
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.mode === "shot"
                    text: "󰹑"
                    font.family: Theme.iconFont; font.pixelSize: 32
                    color: Theme.fgOnAccent
                }
                Rectangle {
                    anchors.centerIn: parent
                    visible: root.mode === "rec"
                    width:  parent.stop ? 26 : 30
                    height: width
                    radius: parent.stop ? 6 : 15
                    color:  Theme.fgOnAccent
                    Behavior on radius { NumberAnimation { duration: 200 } }
                }

                MouseArea {
                    id: bigMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.mode === "shot")  root.shotRequested("", root.shotScope)
                        else if (root.recording)   Svc.ScreenRecorder.stop()
                        else                       root.recordRequested(root.recScope)
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    visible: !(root.mode === "rec" && root.recording)
                    text: root.mode === "shot" ? "Take a screenshot" : "Record the screen"
                    font.family: Theme.textFont; font.pixelSize: 18; font.weight: 800
                    color: Theme.fgMain
                }

                // Recording: time
                Row {
                    visible: root.mode === "rec" && root.recording
                    spacing: 10
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 12; height: 12; radius: 6
                        color: Theme.accentRed
                        SequentialAnimation on opacity {
                            running: root.recording && root.mode === "rec"
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1;    duration: 600; easing.type: Easing.InOutSine }
                        }
                    }
                    Text {
                        text: Svc.ScreenRecorder.elapsedText
                        font.family: Theme.textFont; font.pixelSize: 30; font.weight: 800
                        font.features: { "tnum": 1 }
                        color: Theme.fgMain
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    visible: !(root.mode === "rec" && root.recording)
                    spacing: 6

                    Repeater {
                        model: [{ id: "area", label: "Area" }, { id: "window", label: "Window" }, { id: "screen", label: "Screen" }]
                        delegate: Chip {
                            required property var modelData
                            text: modelData.label
                            on:   (root.mode === "shot" ? root.shotScope : root.recScope) === modelData.id
                            onClicked: root.mode === "shot" ? root.shotScope = modelData.id : root.recScope = modelData.id
                        }
                    }

                    Item { width: 4; height: 30 }

                    Chip {
                        visible: root.mode === "shot"
                        text: "Text (OCR)"; icon: "󱄺"
                        onClicked: root.shotRequested("text", "area")
                    }
                    Chip {
                        visible: root.mode === "shot"
                        text: "Colour"; icon: "󰈊"
                        onClicked: root.colourRequested()
                    }
                    Chip {
                        visible: root.mode === "rec"
                        text: "Desktop"; icon: "󰕾"
                        on: Svc.ScreenRecorder.desktopAudio
                        onClicked: Svc.ScreenRecorder.desktopAudio = !Svc.ScreenRecorder.desktopAudio
                    }
                    Chip {
                        visible: root.mode === "rec"
                        text: "Mic"; icon: "󰍬"
                        on: Svc.ScreenRecorder.mic
                        onClicked: Svc.ScreenRecorder.mic = !Svc.ScreenRecorder.mic
                    }
                }

                Text {
                    text: root.mode === "shot" ? "Opens the area picker · same as Print Screen"
                        : root.recording ? "Recording · the dot in the bar stops it too"
                        : "60 fps · H.264 · Super + Print starts and stops too"
                    font.family: Theme.textFont; font.pixelSize: 12
                    color: Theme.fgMuted
                }
            }
        }
    }
}
