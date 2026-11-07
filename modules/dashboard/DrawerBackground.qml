import QtQuick
import QtQuick.Shapes
import "../../theme.js" as Theme
import "../../utils"

// DrawerBackground — the Dashboard's outline: a panel hanging from the top edge
// of the screen with rounded bottom corners and two inverted corners at the top
// that blend it into the edge, as in Caelestia. Fills its parent; the body is
// inset by `flare` on both sides to leave room for the inverted corners. While
// it unfolds, `bulge` pushes the middle of the bottom edge down (its speed, as
// in Caelestia's jelly); the bump may hang below the item.

Shape {
    id: root

    property real flare:  Theme.radiusOuter    // inverted top corners
    property real radius: Theme.radiusOuter    // bottom corners
    property real bulge:  0                    // how far the bottom edge's middle sags

    readonly property real w: width
    readonly property real h: height
    readonly property real r: Math.min(flare, h / 2)
    readonly property real rb: Math.min(radius, h / 2, (w - 2 * flare) / 2)

    // The bump: a flat middle up to half the body wide, sagging `bulge` px, joined
    // to the bottom edge by S-curves as long as a fillet plus the sag
    readonly property string bump: {
        const cx = w / 2, room = (w - 2 * r - 2 * rb) / 2
        const half = Math.min((w - 2 * r) / 4, 180, room - Theme.radiusOuter)
        const b = Math.min(bulge, h, half)
        if (b < 0.5) return ""
        const x0 = cx - half - Theme.radiusOuter, x1 = cx - half + b
        const x2 = cx + half - b, x3 = cx + half + Theme.radiusOuter
        const s = (x1 - x0) / 2
        return `L ${x0} ${h} C ${x0 + s} ${h} ${x1 - s} ${h + b} ${x1} ${h + b} ` +
               `L ${x2} ${h + b} C ${x2 + s} ${h + b} ${x3 - s} ${h} ${x3} ${h} `
    }

    // Outline without the top edge, so the border never draws along the screen edge
    readonly property string outline:
        `M 0 0 A ${r} ${r} 0 0 1 ${r} ${r} ` +
        `L ${r} ${h - rb} A ${rb} ${rb} 0 0 0 ${r + rb} ${h} ` + bump +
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
