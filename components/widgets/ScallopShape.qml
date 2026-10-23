import QtQuick
import QtQuick.Shapes
import "../../theme.js" as Theme

// ScallopShape — filled blob with `lobes` soft bumps around its edge, r(θ) =
// R · (1 + amplitude · cos(lobes · θ)). Stands in for Caelestia's Material 3
// shapes (M3Shapes): 4 lobes read as a cookie, 8–12 as a sunny / burst shape,
// 0 is a circle. Usable as a mask (layer + OpacityMask).

Item {
    id: root

    property int   lobes:     8
    property real  amplitude: 0.06
    property color color:     Qt.alpha(Theme.accent, 0.18)
    property int   implicitSize: 100

    implicitWidth:  implicitSize
    implicitHeight: implicitSize

    function outline(n, amp, w, h) {
        const pts = [], steps = 180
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

        ShapePath {
            strokeColor: "transparent"
            fillColor:   root.color
            PathPolyline { path: root.outline(root.lobes, root.lobes > 0 ? root.amplitude : 0, root.width, root.height) }
        }
    }
}
