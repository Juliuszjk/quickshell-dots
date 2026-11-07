.pragma library

// GooShape — a liquid body's shape at progress p (0 → 1), shared by the bar's
// dropdowns (BarDropdownMenu) and the tray submenus (TraySubMenu); BarGoo draws
// it. As in the approved mockup: a drop grows out of the origin (ox, oy) in the
// direction (dx, dy) on a neck, then spreads into the target rect with an
// overshoot. `fill` is how far it has spread from the drop (0 while a drop),
// which lets BarGoo square the corners that meet its neighbours.

function shape(p, ox, oy, dx, dy, dropR, target, cornerR) {
    if (p <= 0.001) return { x: 0, y: 0, w: 0, h: 0, r: 0, fill: 0 }
    if (p < 0.38) {
        const a = 1 - Math.pow(1 - p / 0.38, 3)                          // OutCubic
        const r = 5 + (dropR - 5) * a, d = -4 + (dropR + 12) * a
        return { x: ox + dx * d - r, y: oy + dy * d - r, w: 2 * r, h: 2 * r, r: r, fill: 0 }
    }
    const t = (p - 0.38) / 0.62, s = 1.5
    const b = 1 + (s + 1) * Math.pow(t - 1, 3) + s * Math.pow(t - 1, 2)    // OutBack
    const L = (from, to) => from + (to - from) * b
    // The drop where the first phase left it: its near side 8 px past the origin
    const fx = ox + dx * (dropR + 8) - dropR, fy = oy + dy * (dropR + 8) - dropR
    const w = Math.max(0, L(2 * dropR, target.width)), h = Math.max(0, L(2 * dropR, target.height))
    return { x: L(fx, target.x), y: L(fy, target.y), w: w, h: h,
             r: Math.max(0, Math.min(Math.max(cornerR, L(dropR, cornerR)), w / 2, h / 2)),
             fill: Math.min(1, b) }
}

// Everywhere the shape can reach on its way to `target`, overshoot included
function reach(ox, oy, dropR, target) {
    const d = 2 * dropR + 8
    const x0 = Math.min(target.x, ox - d), x1 = Math.max(target.x + target.width, ox + d)
    const y0 = Math.min(target.y, oy - d), y1 = Math.max(target.y + target.height, oy + d)
    const over = 0.1 * Math.max(x1 - x0, y1 - y0)
    return { x: x0 - over, y: y0 - over, width: x1 - x0 + 2 * over, height: y1 - y0 + 2 * over }
}

// Between two shapes (x, y, w, h, r, fill), as `t` runs 0 → 1
function lerp(a, b, t) {
    const L = (u, v) => u + (v - u) * t
    return { x: L(a.x, b.x), y: L(a.y, b.y), w: L(a.w, b.w), h: L(a.h, b.h), r: L(a.r, b.r), fill: L(a.fill, b.fill) }
}
