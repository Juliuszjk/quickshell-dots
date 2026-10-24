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
    property real  panelX:   0     // NotificationPanel under the right block: its left edge
    property real  panelH:   0     // and height; at panelX <= rightEnd it spans the block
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

        // The right block grows down by the notification panel: the screen-side
        // corner (or liquid tail) moves to the panel's bottom, and a panel narrower
        // than the block joins it through an inverted corner. Radii shrink with a
        // short panel, so it grows out of the plain block.
        const P = Math.max(0, panelH), Hb = H + P, px = panelX, flush = px <= f + 0.5
        const k = Math.min(R, P * 0.6), ve = Math.min(v, P * 0.4)
        d += ` M ${f - c} 0 L ${w} 0`
        d += liquid ? ` L ${w} ${Hb + 75} C ${w} ${Hb + 22} ${w - 12} ${Hb} ${w - 3 * R} ${Hb}`
                    : ` L ${w} ${Hb + R}` + arc(R, 0, w - R, Hb)
        if (flush)
            d += ` L ${f + v} ${Hb}` + arc(v, 1, f, Hb - v)
        else
            d += ` L ${px + ve} ${Hb}` + arc(ve, 1, px, Hb - ve) + ` L ${px} ${H + k}` + arc(k, 0, px - k, H)
               + ` L ${f + v} ${H}` + arc(v, 1, f, H - v)
        d += ` L ${f} ${c}` + arc(c, 0, f - c, 0) + " Z"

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
        // The notification panel, as in blocks()
        const P = Math.max(0, panelH), Hb = H + P, px = panelX
        const k = Math.min(R, P * 0.6), ve = Math.min(v, P * 0.4)
        if (px <= f + 0.5) {
            seg(f, Hb - v);     seg(f + v, Hb, v, 0)
        } else {
            seg(f, H - v);      seg(f + v, H, v, 0)
            seg(px - k, H);     seg(px, H + k, k, 1)
            seg(px, Hb - ve);   seg(px + ve, Hb, ve, 0)
        }
        seg(w - T - R, Hb);     seg(w - T, Hb + R, R, 1)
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
