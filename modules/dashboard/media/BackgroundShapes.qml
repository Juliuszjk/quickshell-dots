import QtQuick
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../components/widgets"

// BackgroundShapes — faint scalloped shapes drifting and turning behind the
// Media tab, after Caelestia's; they move only while the player plays.

Item {
    id: root

    property int  count:       14
    property real minSize:     36
    property real maxSize:     124
    property real minSpeed:    4
    property real maxSpeed:    18
    property real maxRotSpeed: 12

    readonly property var palette:   [Theme.accent, Theme.accentBlue, Theme.fgMuted, Theme.border]
    readonly property var opacities: [0.16, 0.16, 0.04, 0.16]

    function rand(min, max)       { return min + Math.random() * (max - min) }
    function signedRand(min, max) { return rand(min, max) * (Math.random() < 0.5 ? -1 : 1) }

    signal scatterRequested()
    property bool _scattered: false
    onWidthChanged: if (width > 0 && height > 0 && !_scattered) { _scattered = true; scatterRequested() }
    onHeightChanged: if (width > 0 && height > 0 && !_scattered) { _scattered = true; scatterRequested() }

    clip: true

    Repeater {
        id: shapes
        model: root.count

        ScallopShape {
            id: shape
            required property int index

            property real vx: root.signedRand(root.minSpeed, root.maxSpeed)
            property real vy: root.signedRand(root.minSpeed, root.maxSpeed)
            property real vr: root.rand(-root.maxRotSpeed, root.maxRotSpeed)
            readonly property int colourIdx: Math.floor(Math.random() * 4)

            implicitSize: root.minSize + (index / root.count) * (root.maxSize - root.minSize)
            lobes:     [0, 4, 6, 7, 9, 12, 8, 16][Math.floor(Math.random() * 8)]
            amplitude: lobes > 9 ? 0.05 : 0.08
            color:     root.palette[colourIdx]
            opacity:   root.opacities[colourIdx]
            rotation:  root.rand(0, 360)

            // Scattered once the tab has its size (it's 0 while the Loader builds it)
            function scatter() {
                x = root.rand(0, Math.max(0, root.width - implicitSize))
                y = root.rand(0, Math.max(0, root.height - implicitSize))
            }
            Component.onCompleted: if (root.width > 0) scatter()
            Connections {
                target: root
                function onScatterRequested() { shape.scatter() }
            }
        }
    }

    FrameAnimation {
        running: root.visible && root.width > 0 && (Svc.Media.active?.isPlaying ?? false)
        onTriggered: {
            const dt = frameTime
            for (let i = 0; i < shapes.count; i++) {
                const s = shapes.itemAt(i)
                if (!s) continue
                s.x += s.vx * dt
                s.y += s.vy * dt
                s.rotation += s.vr * dt
                if (s.x + s.width < 0) s.x = root.width
                else if (s.x > root.width) s.x = -s.width
                if (s.y + s.height < 0) s.y = root.height
                else if (s.y > root.height) s.y = -s.height
            }
        }
    }
}
