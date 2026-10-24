import QtQuick
import QtQuick.Shapes
import "../../theme.js" as Theme
import "../../utils"

// DrawerBackground — the Dashboard's outline: a panel hanging from the top edge
// of the screen with rounded bottom corners and two inverted corners at the top
// that blend it into the edge, as in Caelestia. Fills its parent; the body is
// inset by `flare` on both sides to leave room for the inverted corners.

Shape {
    id: root

    property real flare:  Theme.radiusOuter    // inverted top corners
    property real radius: Theme.radiusOuter    // bottom corners

    readonly property real w: width
    readonly property real h: height
    readonly property real r: Math.min(flare, h / 2)
    readonly property real rb: Math.min(radius, h / 2, (w - 2 * flare) / 2)

    // Outline without the top edge, so the border never draws along the screen edge
    readonly property string outline:
        `M 0 0 A ${r} ${r} 0 0 1 ${r} ${r} ` +
        `L ${r} ${h - rb} A ${rb} ${rb} 0 0 0 ${r + rb} ${h} ` +
        `L ${w - r - rb} ${h} A ${rb} ${rb} 0 0 0 ${w - r} ${h - rb} ` +
        `L ${w - r} ${r} A ${r} ${r} 0 0 1 ${w} 0`

    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor:   Colors.bg
        strokeColor: "transparent"
        PathSvg { path: root.outline + " Z" }
    }
    ShapePath {
        fillColor:   "transparent"
        strokeColor: Theme.border
        strokeWidth: 1
        PathSvg { path: root.outline }
    }
}
