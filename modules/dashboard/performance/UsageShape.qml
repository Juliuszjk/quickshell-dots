import QtQuick
import QtQuick.Shapes
import "../../../theme.js" as Theme

// UsageShape — scalloped blob behind a usage percentage, standing in for
// Caelestia's Material 3 shapes (M3Shapes): more lobes as the load grows
// (4 below 40 %, 8 below 80 %, 12 above). Children are centred by the owner.

Item {
    id: root

    property real  usage:   0          // 0..1
    property color color:   Qt.alpha(Theme.accent, 0.18)
    property int   implicitSize: 100

    readonly property int lobes: usage >= 0.8 ? 12 : usage >= 0.4 ? 8 : 4

    implicitWidth:  implicitSize
    implicitHeight: implicitSize

    // r(θ) = R · (1 + a·cos(nθ)), sampled finely enough to look smooth
    function outline(n, w, h) {
        const pts = [], steps = 180
        const amp = n <= 4 ? 0.08 : n <= 8 ? 0.06 : 0.05
        const R   = Math.min(w, h) / 2 / (1 + amp)
        for (let i = 0; i <= steps; i++) {
            const t = i / steps * Math.PI * 2
            const r = R * (1 + amp * Math.cos(n * t))
            pts.push(Qt.point(w / 2 + r * Math.cos(t), h / 2 + r * Math.sin(t)))
        }
        return pts
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // A slow turn while the shape changes, so the switch reads as motion
        rotation: root.lobes * 15
        Behavior on rotation { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

        ShapePath {
            strokeColor: "transparent"
            fillColor:   root.color
            PathPolyline { path: root.outline(root.lobes, root.width, root.height) }
        }
    }
}
