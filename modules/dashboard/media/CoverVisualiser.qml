import QtQuick
import Qt5Compat.GraphicalEffects
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../components/widgets"

// CoverVisualiser — the cover art in a slowly turning scalloped frame with the
// cava spectrum as radial bars around it, after Caelestia's. The bars start a
// little outside the frame and grow outwards; the frame turns only while playing.

Item {
    id: root

    property int coverSize: 190

    readonly property real centerX:  width / 2
    readonly property real centerY:  height / 2
    readonly property real gap:      10
    readonly property real innerR:   coverSize / 2 + gap
    readonly property real maxLen:   Math.min(width, height) / 2 - innerR - 2
    readonly property int  bars:     Svc.Cava.bars
    readonly property real barWidth: Math.max(2, 2 * Math.PI * innerR / bars - 3)

    readonly property string artUrl: Svc.Media.active?.trackArtUrl || ""
    property string lastArtUrl: ""
    onArtUrlChanged: if (artUrl.length > 0) lastArtUrl = artUrl

    // ── BARS ──────────────────────────────────────────────────────────────────
    Repeater {
        model: root.bars

        Rectangle {
            required property int index
            readonly property real value: Math.max(0.02, Math.min(1, Svc.Cava.values[index] ?? 0))

            x:      root.centerX - width / 2
            y:      root.centerY - root.innerR - height
            width:  root.barWidth
            height: Math.max(width, value * root.maxLen)
            radius: width / 2
            color:  Theme.accent
            Behavior on height { NumberAnimation { duration: 60 } }

            transform: Rotation {
                origin.x: root.barWidth / 2
                origin.y: root.innerR + height
                angle:    index * 360 / root.bars
            }
        }
    }

    // ── COVER ─────────────────────────────────────────────────────────────────
    Item {
        id: cover
        anchors.centerIn: parent
        width:  root.coverSize
        height: root.coverSize

        ScallopShape {
            id: frame
            anchors.fill: parent
            lobes:     9
            amplitude: 0.05
            color:     Theme.bgItem

            RotationAnimation on rotation {
                from: 360; to: 0
                duration: 23500
                loops:    Animation.Infinite
                running:  true
                paused:   !(Svc.Media.active?.isPlaying ?? false)
            }
        }

        Text {
            anchors.centerIn: parent
            visible:        art.status !== Image.Ready
            text:           "󰝚"
            font.family:    Theme.iconFont
            font.pixelSize: root.coverSize * 0.3
            color:          Theme.fgMuted
        }

        Image {
            id: art
            anchors.fill:  parent
            source:        root.lastArtUrl
            fillMode:      Image.PreserveAspectCrop
            asynchronous:  true
            sourceSize:    Qt.size(400, 400)
            visible:       status === Image.Ready
            layer.enabled: visible
            layer.effect:  OpacityMask { maskSource: frame }
        }
    }
}
