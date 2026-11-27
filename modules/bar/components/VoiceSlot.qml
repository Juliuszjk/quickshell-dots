import QtQuick
import "../../../theme.js" as Theme
import "../../../services" as Svc

// VoiceSlot — the voice-commands daemon's mark, the last slot of the workspace
// strip: an accent dot while it listens, a hollow ring while paused, folded away
// while it isn't running. A recognised command opens the dot into a chip with
// the phrase for a moment. Nothing runs while idle: the hold timer only after a
// command, the animations only on a change.

Item {
    id: root

    property bool open: false

    // 0..1 while folding in or out; scales the chip's width, so the strip (and
    // the docked block around it) follows the chip without a second animation
    property real reveal: Svc.VoiceCommands.running ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    width:   chip.width * reveal
    height:  34
    visible: reveal > 0
    opacity: reveal
    clip:    true

    Connections {
        target: Svc.VoiceCommands
        function onRecognised(phrase) {
            label.text = phrase
            root.open = true
            holdTimer.restart()
        }
        function onRunningChanged() {
            if (!Svc.VoiceCommands.running) { holdTimer.stop(); root.open = false }
        }
    }

    Timer {
        id: holdTimer
        interval: 1800
        onTriggered: root.open = false
    }

    Rectangle {
        id: chip
        anchors.verticalCenter: parent.verticalCenter
        height: 22
        radius: 11
        width:  root.open ? label.x + label.implicitWidth + 10 : 22
        color:  Qt.alpha(Theme.accent, root.open ? 0.16 : 0)
        clip:   true
        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation  { duration: 200; easing.type: Easing.OutQuad } }

        Rectangle {
            id: dot
            readonly property bool hollow: Svc.VoiceCommands.paused && !root.open
            x:      7
            anchors.verticalCenter: parent.verticalCenter
            width:  8
            height: 8
            radius: 4
            color:        hollow ? "transparent" : Theme.accent
            border.width: 1.5
            border.color: hollow ? Theme.fgMuted : Theme.accent
            opacity:      hollow ? 0.75 : 1
            Behavior on color   { ColorAnimation  { duration: 200; easing.type: Easing.OutQuad } }
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
        }

        Text {
            id: label
            x: 22
            anchors.verticalCenter: parent.verticalCenter
            font.family:    Theme.textFont
            font.weight:    Font.DemiBold
            font.pixelSize: 13
            color:   Theme.fgMain
            opacity: root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }
        }
    }
}
