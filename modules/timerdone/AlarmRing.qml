pragma ComponentBehavior: Bound

import QtQuick
import "../../theme.js" as Theme

// AlarmRing — a finished timer's big ring: a full accent circle with a bell and
// 0:00 inside. While the alarm rings, two ripples spread from it and the bell
// wiggles once a second (`beat`, 0 → 1 each second, from TimerDone's clock).

Item {
    id: root

    property real size:      330
    property real stroke:    10
    property real digitSize: 84
    property bool ringing:   false
    property real beat:      0
    property string digits:  "0:00"   // an alarm shows its time instead

    implicitWidth:  size
    implicitHeight: size

    function outCubic(t) { return 1 - Math.pow(1 - t, 3) }
    function ease(t)     { return t * t * (3 - 2 * t) }

    // Ripples: the ring's stroke spreading out and thinning (the second 120 ms
    // later), as the mockup's `rip` keyframes
    Repeater {
        model: root.ringing ? [0, 0.12] : []

        Rectangle {
            id: rip
            required property real modelData
            readonly property real t: (root.beat - rip.modelData + 1) % 1
            readonly property real e: root.outCubic(rip.t)
            readonly property real bw: 8 - 7 * rip.e

            anchors.centerIn: parent
            width:        root.size - root.stroke + rip.bw
            height:       rip.width
            radius:       rip.width / 2
            color:        "transparent"
            border.width: rip.bw
            border.color: Theme.accent
            opacity:      0.7 * (1 - rip.e)
            scale:        1 + 0.16 * rip.e
        }
    }

    Rectangle {
        anchors.fill: parent
        radius:       width / 2
        color:        "transparent"
        border.width: root.stroke
        border.color: Theme.accent
    }

    Column {
        anchors.centerIn: parent
        spacing: Math.round(root.size * 0.03)

        // Wiggles in the first half of each second (the mockup's `bellr`)
        Text {
            readonly property var keys: [[0, 0], [0.08, 16], [0.16, -14], [0.24, 10], [0.32, -6], [0.5, 0]]
            anchors.horizontalCenter: parent.horizontalCenter
            text:           "\u{F009E}"
            font.family:    Theme.iconFont
            font.pixelSize: Math.round(root.size * 0.12)
            color:          Theme.accent
            rotation: {
                if (!root.ringing) return 0
                const b = root.beat
                for (let i = 1; i < keys.length; i++) {
                    const [t0, a0] = keys[i - 1], [t1, a1] = keys[i]
                    if (b <= t1) return a0 + (a1 - a0) * root.ease((b - t0) / (t1 - t0))
                }
                return 0
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:               root.digits
            font.family:        Theme.textFont
            font.pixelSize:     root.digitSize
            font.weight:        Font.Light
            font.letterSpacing: -0.03 * root.digitSize
            font.features:      { "tnum": 1 }
            color:              Theme.fgMain
        }
    }
}
