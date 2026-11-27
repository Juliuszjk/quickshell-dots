import QtQuick
import QtQuick.Shapes
import "../../../services" as Svc
import "../../../theme.js" as Theme

// BarBackground — one shape behind the bar in the merged styles: the workspaces
// block, the right-side block and the title tab hang from the top edge and end
// in the Dashboard drawer's inverted corners; their outer ends run into the
// screen sides ("docked", "liquid") or into a frame around the screen ("frame").
// The title tab splits in two while a timer and the stopwatch both show
// (TitleCenter), and a finished timer's tab is tinted. Open dropdowns hang from
// it as liquid, drawn over it by BarGoo.

Shape {
    id: root

    property real  leftEnd:  0     // inner edge of the left block's body
    property real  rightEnd: 0     // inner edge of the right block's body
    property real  leftP:    1     // focus mode: how far each block is out of the top edge
    property real  rightP:   1     // (0 gone, 1 full height; OutBack overshoots it)
    // The title tab(s): [{ l, r, hf }], left and right edge and height (1 = the
    // bar's; focus mode and the split's dip and gulp change it). Tabs may overlap
    property var   tabs:     []
    property int   tintTab:  -1                // a tab drawn over in tintColor
    property color tintColor: "transparent"
    // Their span, for BarGoo (a body never hangs from the gap between them)
    readonly property real titleL: tabs.length ? Math.min(...tabs.map(t => t.l)) : 0
    readonly property real titleR: tabs.length ? Math.max(...tabs.map(t => t.r)) : 0
    property real  panelX:   0     // NotificationPanel under the right block: its left edge
    property real  panelH:   0     // and height; at panelX <= rightEnd it spans the block
    property color color

    readonly property real barH:   Svc.BarStyle.barH
    readonly property real frameW: Svc.BarStyle.frameW

    readonly property string style: Svc.BarStyle.style
    readonly property bool   framed: Svc.BarStyle.frame   // not in focus mode
    readonly property real   w: width
    readonly property real   h: height
    readonly property real   v: Theme.radiusInner      // convex bottom corners
    readonly property real   r: Theme.radiusOuter      // inverted corners, frame corners

    visible: Svc.BarStyle.merged
    preferredRendererType: Shape.GeometryRenderer
    antialiasing: true

    // ── PATH ──────────────────────────────────────────────────────────────────
    function arc(rad, sweep, x, y) { return ` A ${rad} ${rad} 0 0 ${sweep} ${x} ${y}` }

    // Blocks and the tab for "docked" / "liquid" (and "frame" in focus mode),
    // each a clockwise subpath. A block partly out of the top edge (leftP,
    // rightP) is that much of its height, its corners and tail scaled with it
    function blocks() {
        const H = barH, e = leftEnd, f = rightEnd
        const liquid = style === "liquid"
        let d = ""

        if (leftP > 0.001) {
            const s = Math.min(1, leftP), R = r * s, c = R, vl = v * s, Hl = H * leftP
            d += `M 0 0 L ${e + c} 0` + arc(c, 0, e, c) + ` L ${e} ${Hl - vl}` + arc(vl, 1, e - vl, Hl)
            d += liquid ? ` L ${3 * R} ${Hl} C ${12 * s} ${Hl} 0 ${Hl + 22 * s} 0 ${Hl + 75 * s} Z`
                        : ` L ${R} ${Hl}` + arc(R, 0, 0, Hl + R) + " Z"
        }

        // The right block grows down by the notification panel: the screen-side
        // corner (or liquid tail) moves to the panel's bottom, and a panel narrower
        // than the block joins it through an inverted corner. Radii shrink with a
        // short panel, so it grows out of the plain block.
        if (rightP > 0.001) {
            const s = Math.min(1, rightP), R = r * s, c = R, vr = v * s, Hr = H * rightP
            const P = Math.max(0, panelH), Hb = Hr + P, px = panelX, flush = px <= f + 0.5
            const k = Math.min(R, P * 0.6), ve = Math.min(vr, P * 0.4)
            d += ` M ${f - c} 0 L ${w} 0`
            d += liquid ? ` L ${w} ${Hb + 75 * s} C ${w} ${Hb + 22 * s} ${w - 12 * s} ${Hb} ${w - 3 * R} ${Hb}`
                        : ` L ${w} ${Hb + R}` + arc(R, 0, w - R, Hb)
            if (flush)
                d += ` L ${f + vr} ${Hb}` + arc(vr, 1, f, Hb - vr)
            else
                d += ` L ${px + ve} ${Hb}` + arc(ve, 1, px, Hb - ve) + ` L ${px} ${Hr + k}` + arc(k, 0, px - k, Hr)
                   + ` L ${f + vr} ${Hr}` + arc(vr, 1, f, Hr - vr)
            d += ` L ${f} ${c}` + arc(c, 0, f - c, 0) + " Z"
        }

        return d.trim()
    }

    // A title tab as its own clockwise subpath: under the winding fill, tabs
    // overlapping each other (the split) or the frame's top strip join it. Its
    // inverted corners sit on `top` (the frame's inner edge); above them it runs
    // straight up to the screen edge, so it shares no edge with the frame
    function tab(t) {
        const a = t.l, b = t.r, top = framed ? frameW : 0
        if (b - a < 0.5 || t.hf <= 0.001) return ""
        const s = Math.min(1, t.hf), Hh = barH * t.hf
        if (Hh <= top + 1) return ""   // still inside the frame strip while it slides
        const c = (framed ? r - frameW : r) * s, vv = Math.min(v * s, (b - a) / 2, (Hh - top) / 2)
        return ` M ${a - c} 0 L ${b + c} 0 L ${b + c} ${top}` + arc(c, 0, b, top + c) + ` L ${b} ${Hh - vv}`
             + arc(vv, 1, b - vv, Hh) + ` L ${a + vv} ${Hh}` + arc(vv, 1, a, Hh - vv) + ` L ${a} ${top + c}`
             + arc(c, 0, a - c, top) + " Z"
    }
    function tabsPath() { return tabs.map(t => tab(t)).join("") }

    // "frame": the screen minus a hole; the hole's outline is listed clockwise
    // (easier to follow) and emitted reversed, so it cancels the outer rectangle
    // under the winding fill
    function frame() {
        const R = r, T = frameW, H = barH, c = R - T, e = leftEnd, f = rightEnd
        const pts = [[T, h - T - R]]
        const seg = (x, y, rad, s) => pts.push([x, y, rad || 0, s || 0])

        seg(T, H + R);          seg(T + R, H, R, 1)
        seg(e - v, H);          seg(e, H - v, v, 0)
        seg(e, T + c);          seg(e + c, T, c, 1)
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

    ShapePath {
        fillColor:   root.color
        strokeColor: "transparent"
        fillRule:    ShapePath.WindingFill

        PathSvg {
            path: !root.visible || root.w <= 0 ? ""
                : (root.framed ? root.frame() : root.blocks()) + root.tabsPath()
        }
    }

    // A finished timer's tab, flashing, then tinted until dismissed
    ShapePath {
        fillColor:   root.tintColor
        strokeColor: "transparent"
        fillRule:    ShapePath.WindingFill

        PathSvg {
            path: !root.visible || root.tintTab < 0 || root.tintTab >= root.tabs.length || root.tintColor.a <= 0
                  ? "" : root.tab(root.tabs[root.tintTab]).trim()
        }
    }
}
