import QtQuick
import QtQuick.Shapes
import "../../../services" as Svc
import "../../../theme.js" as Theme

// BarBackground — one shape behind the bar in the merged styles: the workspaces
// block, the right-side block and the title tab hang from the top edge and end
// in the Dashboard drawer's inverted corners; their outer ends run into the
// screen sides ("docked", "liquid") or into a frame around the screen ("frame").
// Open dropdowns add their bodies to the same path, so overlaps paint once.

Shape {
    id: root

    property real  leftEnd:  0     // inner edge of the left block's body
    property real  rightEnd: 0     // inner edge of the right block's body
    property real  titleL:   0     // the title tab's body; hidden while titleR <= titleL
    property real  titleR:   0
    property real  titleB:   0     // its bottom (Apollo's card grows it); at least barH
    property Item  menuLayer: null // its visible BarDropdownMenus join the shape
    property color color

    readonly property real barH:   Svc.BarStyle.barH
    readonly property real frameW: Svc.BarStyle.frameW

    readonly property string style: Svc.BarStyle.style
    readonly property real   w: width
    readonly property real   h: height
    readonly property real   v: Theme.radiusInner      // convex bottom corners
    readonly property real   r: Theme.radiusOuter      // inverted corners, frame corners

    visible: Svc.BarStyle.merged
    preferredRendererType: Shape.GeometryRenderer
    antialiasing: true

    // ── PATH ──────────────────────────────────────────────────────────────────
    function arc(rad, sweep, x, y) { return ` A ${rad} ${rad} 0 0 ${sweep} ${x} ${y}` }

    // Blocks and the tab for "docked" / "liquid", each a clockwise subpath
    function blocks() {
        const R = r, c = R, H = barH, e = leftEnd, f = rightEnd
        const liquid = style === "liquid"

        let d = `M 0 0 L ${e + c} 0` + arc(c, 0, e, c) + ` L ${e} ${H - v}` + arc(v, 1, e - v, H)
        d += liquid ? ` L ${3 * R} ${H} C 12 ${H} 0 ${H + 22} 0 ${H + 75} Z`
                    : ` L ${R} ${H}` + arc(R, 0, 0, H + R) + " Z"

        d += ` M ${f - c} 0 L ${w} 0`
        d += liquid ? ` L ${w} ${H + 75} C ${w} ${H + 22} ${w - 12} ${H} ${w - 3 * R} ${H}`
                    : ` L ${w} ${H + R}` + arc(R, 0, w - R, H)
        d += ` L ${f + v} ${H}` + arc(v, 1, f, H - v) + ` L ${f} ${c}` + arc(c, 0, f - c, 0) + " Z"

        if (titleR > titleL) {
            const a = titleL, b = titleR, B = Math.max(H, titleB)
            d += ` M ${a - c} 0 L ${b + c} 0` + arc(c, 0, b, c) + ` L ${b} ${B - v}` + arc(v, 1, b - v, B)
               + ` L ${a + v} ${B}` + arc(v, 1, a, B - v) + ` L ${a} ${c}` + arc(c, 0, a - c, 0) + " Z"
        }
        return d
    }

    // "frame": the screen minus a hole; the hole's outline is listed clockwise
    // (easier to follow) and emitted reversed, so it cancels the outer rectangle
    // under the winding fill while the dropdowns (clockwise) still add to it
    function frame() {
        const R = r, T = frameW, H = barH, c = R - T, e = leftEnd, f = rightEnd
        const pts = [[T, h - T - R]]
        const seg = (x, y, rad, s) => pts.push([x, y, rad || 0, s || 0])

        seg(T, H + R);          seg(T + R, H, R, 1)
        seg(e - v, H);          seg(e, H - v, v, 0)
        seg(e, T + c);          seg(e + c, T, c, 1)
        if (titleR > titleL) {
            const a = titleL, b = titleR, B = Math.max(H, titleB)
            seg(a - c, T);      seg(a, T + c, c, 1)
            seg(a, B - v);      seg(a + v, B, v, 0)
            seg(b - v, B);      seg(b, B - v, v, 0)
            seg(b, T + c);      seg(b + c, T, c, 1)
        }
        seg(f - c, T);          seg(f, T + c, c, 1)
        seg(f, H - v);          seg(f + v, H, v, 0)
        seg(w - T - R, H);      seg(w - T, H + R, R, 1)
        seg(w - T, h - T - R);  seg(w - T - R, h - T, R, 1)
        seg(T + R, h - T);      seg(T, h - T - R, R, 1)

        let d = `M 0 0 L ${w} 0 L ${w} ${h} L 0 ${h} Z M ${pts[pts.length - 1][0]} ${pts[pts.length - 1][1]}`
        for (let i = pts.length - 1; i > 0; i--) {
            const [x, y] = pts[i - 1], rad = pts[i][2]
            d += rad > 0 ? arc(rad, 1 - pts[i][3], x, y) : ` L ${x} ${y}`
        }
        return d + " Z"
    }

    function menus() {
        if (!menuLayer) return ""
        return Array.from(menuLayer.children)
            .filter(m => m.isVisible && m.bodyPath !== undefined)
            .map(m => m.bodyPath)
            .join(" ")
    }

    ShapePath {
        fillColor:   root.color
        strokeColor: "transparent"
        fillRule:    ShapePath.WindingFill

        PathSvg {
            path: !root.visible || root.w <= 0 ? ""
                : (root.style === "frame" ? root.frame() : root.blocks()) + " " + root.menus()
        }
    }
}
