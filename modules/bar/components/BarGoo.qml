pragma ComponentBehavior: Bound

import QtQuick
import "../../../services" as Svc
import "../../../theme.js" as Theme

// BarGoo — the bar's dropdown bodies, drawn as liquid: a body drips out of the
// bar (merged styles) or out of its pill (pills style) on a neck, hangs from it
// on fillets and fuses with a body next to it, such as a tray submenu flowing
// out of its menu's side (shaders/goo.frag, a port of Caelestia's Blobs).
// BarDropdownMenu and TraySubMenu animate each body's shape (`goo`); this item
// gathers the shown ones, squares the corners that meet the bar, a pill or each
// other, as Caelestia's corner fill does, and feeds the shader. With pills it
// also draws the shown menus' pills, which their owners hide meanwhile. It
// exists only while a dropdown is shown and covers just the bodies' columns, so
// an idle bar costs nothing.

Item {
    id: root

    property Item  menuHost:   null   // Bar's menu layer: its shown dropdowns are drawn here
    property Item  background: null   // BarBackground: the bar the bodies join
    property color color
    property real  leftEnd:    0      // the bar's geometry, as BarBackground gets it
    property real  rightEnd:   0
    property real  titleL:     0
    property real  titleR:     0
    property real  panelX:     0
    property real  panelH:     0
    // Other bodies hanging from the top edge, with the menus' API (isVisible,
    // open, goo, gooReach, fromBar): the timer-done curtain and its drips
    property var   extra:      []

    readonly property real k:     Theme.radiusInner   // fillet radius = smooth-min radius
    readonly property real barH:  Svc.BarStyle.barH
    readonly property real inset: Svc.BarStyle.frame ? Svc.BarStyle.frameW : 0
    readonly property bool merged: Svc.BarStyle.merged
    readonly property rect none:  Qt.rect(0, 0, 0, 0)

    // ── BODIES ────────────────────────────────────────────────────────────────
    // Up to `slots` at once (the shader's uniforms): a menu with several levels
    // of submenus plus closing and opening menus fits. Past that the open ones
    // go first, as a closing body's content has already faded out. With pills a
    // shown dropdown counts before its body has grown, as its pill is drawn here
    readonly property int slots: 8
    readonly property var menus: !menuHost ? [] : Array.from(menuHost.children).concat(extra)
        .filter(m => m.isVisible && m.goo !== undefined && (m.goo.w > 0 || (!merged && m.fromBar !== false)))
        .sort((a, b) => (b.open ? 1 : 0) - (a.open ? 1 : 0))
        .slice(0, slots)

    // Pills style: the shown dropdowns' pills (stadiums), part of the shape
    function pillOf(m) { return !merged && m.fromBar !== false && m.pill.width > 0 ? m.pill : none }

    // Bar parts: left block, title tab, right block, notification panel. They run
    // on past the top edge and the screen sides, so only their inner edges count
    readonly property real out: 2 * k
    readonly property var blocks: !merged ? [none, none, none, none] : [
        Qt.rect(-out, -out, leftEnd + out, barH + out),
        titleR > titleL ? Qt.rect(titleL, -out, titleR - titleL, barH + out) : Qt.rect(0, 0, 0, 0),
        Qt.rect(rightEnd, -out, width - rightEnd + out, barH + out),
        panelH > 0.5 ? Qt.rect(panelX, -out, width - panelX + out, barH + panelH + out) : Qt.rect(0, 0, 0, 0)
    ]

    function smoothstep(e0, e1, x) {
        const t = Math.max(0, Math.min(1, (x - e0) / (e1 - e0)))
        return t * t * (3 - 2 * t)
    }
    function sdBox(px, py, r) {
        const dx = Math.abs(px - r.x - r.width / 2) - r.width / 2
        const dy = Math.abs(py - r.y - r.height / 2) - r.height / 2
        return Math.hypot(Math.max(dx, 0), Math.max(dy, 0)) + Math.min(Math.max(dx, dy), 0)
    }

    // One body's shader input. A body flush with a side of the block it hangs
    // from would bulge out at that side under the smooth-min (both shapes are
    // equally close there), so it grows up into the block instead, hidden by it,
    // and merges only with the rest of the block: that side stays straight
    function body(m, others) {
        const g = m.goo
        let x = g.x, y = g.y, w = g.w, h = g.h
        let own = none, skip = -1
        // A sinking body slides away from its place: it follows its shape
        const bx = m.sinking ? g.x : m.bodyX, bw = m.sinking ? g.w : m.menuW
        for (let j = 0; j < (m.fromBar === false ? 0 : blocks.length); j++) {
            const B = blocks[j], br = B.x + B.width
            if (B.width <= 0 || bx < B.x - 0.5 || bx + bw > br + 0.5) continue
            const sharedL = Math.abs(bx - B.x) < 0.5
            const sharedR = Math.abs(bx + bw - br) < 0.5
            if (sharedL || sharedR) {
                skip = j
                const l = sharedL ? B.x + out : B.x, r = sharedR ? br - out : br
                if (r > l) own = Qt.rect(l, B.y, r - l, B.height)
                const top = y + (B.y - m.neckY) * g.fill
                h += y - top
                y = top
            }
            break
        }

        // Corner fill: a corner on another shape's edge goes square, so the
        // fillet the smooth-min draws there starts from a clean corner; far
        // outside or deep inside it keeps its radius. Not while still a drop.
        const cx = [x + w, x + w, x, x], cy = [y, y + h, y + h, y]
        const rad = [], base = Math.min(g.r, w / 2, h / 2)
        for (let c = 0; c < 4; c++) {
            const sds = merged ? [cx[c] - inset, cy[c] - inset, width - inset - cx[c]] : []
            for (const B of blocks) if (B.width > 0) sds.push(sdBox(cx[c], cy[c], B))
            for (const P of pills) if (P.width > 0) sds.push(sdBox(cx[c], cy[c], P))
            for (const o of others) if (o.goo.w > 0) sds.push(sdBox(cx[c], cy[c], Qt.rect(o.goo.x, o.goo.y, o.goo.w, o.goo.h)))
            let f = 1
            for (const sd of sds) f = Math.min(f, Math.max(smoothstep(0, k, sd), smoothstep(0, -k, sd)))
            rad.push(Math.max(base * (1 - g.fill * (1 - f)), Math.min(2, base)))
        }
        return { rect: w > 0 ? Qt.rect(x, y, w, h) : none, radii: Qt.vector4d(rad[0], rad[1], rad[2], rad[3]),
                 own: own, skip: skip }
    }

    readonly property var pills:  menus.map(m => pillOf(m))
    readonly property var bodies: menus.map(m => body(m, menus.filter(o => o !== m)))

    // Area the shader covers: every shown body's reach, from the top edge (the
    // neck and fillets) down past its overshoot. Snapped to 32 px so it (and the
    // texture of the bar under it) is reallocated only when a body appears
    readonly property rect area: {
        if (menus.length === 0) return none
        let x0 = width, x1 = 0, y1 = 0
        for (const m of menus) {
            const r = m.gooReach
            x0 = Math.min(x0, r.x)
            x1 = Math.max(x1, r.x + r.width)
            y1 = Math.max(y1, r.y + r.height)
        }
        const s = 32
        x0 = Math.max(0, Math.floor((x0 - out) / s) * s)
        x1 = Math.min(width, Math.ceil((x1 + out) / s) * s)
        y1 = Math.min(height, Math.ceil((y1 + out) / s) * s)
        return Qt.rect(x0, 0, x1 - x0, y1)
    }

    // ── SHADER ────────────────────────────────────────────────────────────────
    Loader {
        active: root.menus.length > 0 && root.background !== null
        sourceComponent: ShaderEffect {
            readonly property var  b: root.bodies
            readonly property rect none: root.none
            readonly property var  zero: Qt.vector4d(0, 0, 0, 0)
            function at(list, i, key, empty) { return list.length > i ? (key ? list[i][key] : list[i]) : empty }

            x:      root.area.x
            y:      root.area.y
            width:  root.area.width
            height: root.area.height

            property rect     box:       root.area
            property color    fill:      Qt.rgba(root.color.r, root.color.g, root.color.b, 1)
            property real     alpha:     root.color.a
            property real     smoothing: root.k
            property real     barRadius: Theme.radiusInner
            property real     useBar:    root.merged ? 1 : 0
            // With pills the screen's edges don't join in (bodies keep a margin)
            property vector4d walls:     root.merged ? Qt.vector4d(root.inset, root.inset, root.width - root.inset, 0)
                                                     : Qt.vector4d(-1e5, -1e5, 1e5, 0)
            property rect     block0:    root.blocks[0]
            property rect     block1:    root.blocks[1]
            property rect     block2:    root.blocks[2]
            property rect     block3:    root.blocks[3]
            property rect     menu0:     at(b, 0, "rect", none)
            property rect     menu1:     at(b, 1, "rect", none)
            property rect     menu2:     at(b, 2, "rect", none)
            property rect     menu3:     at(b, 3, "rect", none)
            property rect     menu4:     at(b, 4, "rect", none)
            property rect     menu5:     at(b, 5, "rect", none)
            property rect     menu6:     at(b, 6, "rect", none)
            property rect     menu7:     at(b, 7, "rect", none)
            property vector4d radii0:    at(b, 0, "radii", zero)
            property vector4d radii1:    at(b, 1, "radii", zero)
            property vector4d radii2:    at(b, 2, "radii", zero)
            property vector4d radii3:    at(b, 3, "radii", zero)
            property vector4d radii4:    at(b, 4, "radii", zero)
            property vector4d radii5:    at(b, 5, "radii", zero)
            property vector4d radii6:    at(b, 6, "radii", zero)
            property vector4d radii7:    at(b, 7, "radii", zero)
            property rect     own0:      at(b, 0, "own", none)
            property rect     own1:      at(b, 1, "own", none)
            property rect     own2:      at(b, 2, "own", none)
            property rect     own3:      at(b, 3, "own", none)
            property rect     own4:      at(b, 4, "own", none)
            property rect     own5:      at(b, 5, "own", none)
            property rect     own6:      at(b, 6, "own", none)
            property rect     own7:      at(b, 7, "own", none)
            property vector4d skip0:     Qt.vector4d(at(b, 0, "skip", -1), at(b, 1, "skip", -1),
                                                     at(b, 2, "skip", -1), at(b, 3, "skip", -1))
            property vector4d skip1:     Qt.vector4d(at(b, 4, "skip", -1), at(b, 5, "skip", -1),
                                                     at(b, 6, "skip", -1), at(b, 7, "skip", -1))
            property rect     pill0:     at(root.pills, 0, "", none)
            property rect     pill1:     at(root.pills, 1, "", none)
            property rect     pill2:     at(root.pills, 2, "", none)
            property rect     pill3:     at(root.pills, 3, "", none)
            property rect     pill4:     at(root.pills, 4, "", none)
            property rect     pill5:     at(root.pills, 5, "", none)
            property rect     pill6:     at(root.pills, 6, "", none)
            property rect     pill7:     at(root.pills, 7, "", none)
            property int      count:     b.length
            property var      bar:       barSource

            // The bar's own pixels under this item: what the bodies are added to
            // (merged styles only; with pills there is no bar shape)
            ShaderEffectSource {
                id: barSource
                width: 0; height: 0
                sourceItem: root.merged ? root.background : null
                sourceRect: root.area
                hideSource: false
                live:       root.merged
            }

            fragmentShader: Qt.resolvedUrl("../shaders/goo.frag.qsb")
        }
    }
}
