import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../shared"

// SoundTile — the default output and input device, one chip each, switched
// with a click (Svc.Audio.setDefault). With a Bluetooth headset as the output,
// a Music / Call row switches its profile (A2DP or HFP with the headset's mic)
// through scripts/bt-toggle, as Settings → Audio does.

Tile {
    id: root

    implicitHeight: col.implicitHeight + 24

    // The BT sink's profile: "a2dp-sink" for music, "headset-head-unit…" for calls
    readonly property string btProfile: {
        const n = Svc.Audio.sink
        return n && String(n.name).startsWith("bluez_") ? (n.properties["api.bluez5.profile"] ?? "") : ""
    }
    property bool switching: false

    // Switching drops the headset's sink for a moment; the row stays (no jump)
    // and only goes once the headset has been gone for a few seconds
    property string shownProfile: btProfile
    onBtProfileChanged: {
        if (btProfile !== "") {
            shownProfile = btProfile
            switching = false
            goneTimer.stop()
        } else {
            goneTimer.restart()
        }
    }
    Timer {
        id: goneTimer
        interval: 6000
        onTriggered: { root.shownProfile = ""; root.switching = false }
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12; leftMargin: 14; rightMargin: 14 }
        spacing: 8

        // Headset mode
        RowLayout {
            Layout.fillWidth: true
            visible: root.shownProfile !== ""
            spacing: 6
            Repeater {
                model: [{ id: "music", label: "Music", icon: "󰝚" }, { id: "call", label: "Call + mic", icon: "󰏲" }]
                delegate: Chip {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.label
                    icon: modelData.icon
                    on: (root.shownProfile.startsWith("a2dp") ? "music" : "call") === modelData.id
                    opacity: root.switching ? 0.5 : 1
                    onClicked: if (!on && !root.switching) {
                        root.switching = true
                        Quickshell.execDetached([Quickshell.shellDir + "/scripts/bt-toggle"])
                    }
                }
            }
        }

        Repeater {
            model: [{ label: "Sound output", out: true }, { label: "Microphone", out: false }]
            delegate: ColumnLayout {
                id: group
                required property var modelData
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: group.modelData.label
                    font.family: Theme.textFont; font.pixelSize: 11; font.weight: 700
                    font.letterSpacing: 0.6; font.capitalization: Font.AllUppercase
                    color: Qt.alpha(Theme.fgMain, 0.62)
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: group.modelData.out ? Svc.Audio.sinks : Svc.Audio.sources
                        delegate: Chip {
                            required property var modelData
                            maxTextWidth: 200
                            icon: group.modelData.out ? (Svc.Audio.labelOf(modelData).match(/bud|head|ear|bluez/i) ? "󰋋" : "󰓃") : "󰍬"
                            text: Svc.Audio.labelOf(modelData)
                            on:   modelData === (group.modelData.out ? Svc.Audio.sink : Svc.Audio.source)
                            onClicked: Svc.Audio.setDefault(modelData)
                        }
                    }
                }
            }
        }
    }
}
