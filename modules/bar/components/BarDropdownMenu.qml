import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "GooShape.js" as Goo

// BarDropdownMenu — shared shell of the bar's dropdowns (Wi-Fi, Bluetooth, tray).
// It lives in the bar's own layer surface (reparented to `overlay`, below the
// pills) instead of a separate popup window, so Hyprland blurs it in the same
// pass as the bar. The body is liquid: it animates `goo`, the shape BarGoo
// draws, dripping out of the pill and fused with it through fillets. With
// separate pills BarGoo also draws the pill itself, so the owner hides its own
// pill background while `isVisible` and nothing changes on screen. In the merged
// bar styles (overlay.merged) the body hangs from the bar's bottom edge instead.
// Content goes into a column inside the body.

Item {
    id: root

    // ── API ───────────────────────────────────────────────────────────────────
    property Item  overlay:     null   // Bar's menu layer: full-window item below the pills
    property Item  anchorItem:  null   // the pill
    property var   triggerItem: null   // non-null while the menu should be open
    property int   minMenuW:    280
    property bool  canClose:    true
    property bool  wantsKeyboard: false   // a text field is shown: the bar takes the keyboard
    property Item  extraHitArea: null   // more input area while shown (tray submenus)
    property bool  keepOpen:    false   // hovered elsewhere (a submenu): the close timer waits
    property real  dropX:       NaN     // where the drop leaves the pill (default: its centre)
    property bool  sinks:       false   // another menu opening absorbs this body (tray, updates)
    property bool  absorbs:     false   // opening, it absorbs whichever menu is shown (updates)
    property bool  alignRight:  false   // hangs in the top-right corner (updates panel)
    property bool  centred:     true    // pills: centred under the pill, not left-aligned with it
    property int   closeDelay:  350     // grace time after the pointer leaves
    property bool  closeOnLeave: true   // leaving it starts the close (updates: once its body was entered)
    property bool  resizing:    false   // the content animates its own height: follow it

    readonly property bool open: triggerItem !== null
    default property alias content: menuColumn.data

    readonly property bool  isVisible: anchorItem !== null && (open || gooP > 0.001 || sinking)
    readonly property alias bodyHover: bodyHover
    readonly property alias hitArea:   hitArea

    signal requestClose()

    parent:  overlay
    anchors.fill: parent
    visible: isVisible

    onIsVisibleChanged: {
        if (!root.overlay) return
        if (root.isVisible) {
            root.claim()
            root.updateGeometry()
        } else {
            root._instant = false
            // Another menu may still be shown (opened while this one was), so
            // hand it the input mask instead of dropping it, an open one first
            if (root.overlay.activeMenu === root) {
                const rest = Array.from(root.overlay.children)
                    .filter(m => m !== root && m.isVisible && m.hitArea !== undefined)
                root.overlay.activeMenu = rest.find(m => m.open) ?? rest[0] ?? null
            }
        }
    }

    // Shown (or reopened while still draining): this menu takes the input mask,
    // and the menu that had it makes way, even one its content keeps open
    // (canClose: a password field, dropped with it), so two never overlap
    function claim() {
        const prev = root.overlay.activeMenu
        if (prev && prev !== root && prev.isVisible && prev.anchorItem === root.anchorItem)
            root.takeOver(prev)
        else if (prev && prev !== root && prev.isVisible && (prev.sinks || root.absorbs) && !prev.sinking)
            prev.sinkInto(root)
        else if (prev && prev !== root && prev.open)
            prev.requestClose()
        root.overlay.activeMenu = root
    }

    // Two menus on one pill (Wi-Fi, Bluetooth) would overlap half-transparent
    // while one folds and the other unfolds, so the new one starts at the old
    // one's shape and morphs from there, and the old one disappears at once
    // (it may not have closed yet, so it stays instant until it's hidden)
    property bool _instant: false
    function takeOver(prev) {
        root._instant = true
        root.fullH    = prev.fullH
        root.gooTo(prev.gooP)
        root._instant = false
        root.fullH    = root.targetH
        root.gooTo(root.open ? 1 : 0)

        prev._instant = true
        prev.gooTo(0)
    }

    // ── CLOSING ───────────────────────────────────────────────────────────────
    Timer {
        id: closeTimer
        interval: root.closeDelay
        onTriggered: if (!root.menuHovered && !root.keepOpen && root.canClose) root.requestClose()
    }

    function scheduleClose() { if (!root.menuHovered && root.canClose) closeTimer.restart() }
    function cancelClose()   { closeTimer.stop() }

    onTriggerItemChanged: triggerItem ? cancelClose() : scheduleClose()

    // ── GEOMETRY ──────────────────────────────────────────────────────────────
    readonly property bool merged: overlay ? overlay.merged : false
    readonly property real edgeL:  merged ? overlay.inset : 0
    readonly property real edgeR:  root.width - edgeL

    // The pill's rectangle in our coordinates; refreshed when it can have moved
    property rect pill: Qt.rect(0, 0, 0, 0)
    function updateGeometry() {
        if (!root.anchorItem || !root.parent) return
        const p = root.anchorItem.mapToItem(root, 0, 0)
        root.pill = Qt.rect(p.x, p.y, root.anchorItem.width, root.anchorItem.height)
    }
    Connections {
        target: root.anchorItem
        function onWidthChanged() { root.updateGeometry() }
        function onXChanged()     { root.updateGeometry() }
    }
    // Pills shift when their neighbours resize (tray icons, battery text)
    Timer {
        interval: 250
        repeat:   true
        running:  root.isVisible
        onTriggered: root.updateGeometry()
    }
    onWidthChanged: updateGeometry()

    readonly property real fillet:  Theme.radiusInner
    readonly property real cornerR: Theme.radiusInner
    readonly property real margin:  12   // from the screen edge

    readonly property bool isCompact: pill.width < root.minMenuW - 15
    readonly property real contentW:  menuColumn.implicitWidth + 16
    readonly property real fitW:      isCompact ? Math.max(root.minMenuW, contentW) : Math.max(pill.width, contentW)
    // Snapped left, a body ending under the left block's convex corner would
    // leave a gap beside it, so it runs flush with the block's side instead
    readonly property real blockR:    merged ? overlay.blockR : 0
    readonly property real menuW:     snapL && edgeL + fitW > blockR - cornerR - 0.5 && edgeL + fitW < blockR
                                      ? blockR - edgeL : fitW

    // Body: under the pill, left-aligned with it, pushed left if it would leave the
    // screen. Merged, a body that reaches the margin snaps to the screen side
    // With pills it hangs centred under its pill, fused on both sides. A side
    // that would end near the pill's side (a pill at the screen edge) would dent
    // the outline, so it moves in under the pill by `sideGap`
    readonly property real sideGap: 24
    readonly property real clampedX: {
        const lo = edgeL + root.margin, hi = edgeR - root.margin - fitW
        if (merged || !centred) return Math.max(lo, Math.min(alignRight ? edgeR : pill.x, hi))
        const pr = pill.x + pill.width
        let x = Math.max(lo, Math.min(pill.x + pill.width / 2 - fitW / 2, hi))
        if (Math.abs(x + fitW - pr) < sideGap) x = pr - sideGap - fitW
        if (Math.abs(x - pill.x) < sideGap)    x = pill.x + sideGap
        return Math.max(lo, Math.min(x, hi))
    }
    readonly property bool snapL: merged && clampedX <= edgeL + root.margin + 0.5
    readonly property bool snapR: merged && !snapL && clampedX + menuW >= edgeR - root.margin - 0.5
    // A body this close to the right block's inner edge has no bar above its
    // left fillet, so it lines up with the block and its side runs into it
    readonly property real blockL: merged ? overlay.blockL : 0
    readonly property bool snapB:  merged && !snapL && Math.abs(clampedX - blockL) < fillet + cornerR
    readonly property real bodyX: snapL ? edgeL : (snapR ? edgeR - menuW : (snapB ? blockL : clampedX))
    readonly property real neckY: merged ? overlay.edgeY : pill.y + pill.height
    // With pills a body flush with its pill looks off: it hangs a little lower,
    // and the smooth-min (it bridges ≈8 px at k = 16) still fuses the gap into
    // a liquid waist
    readonly property real dropGap: 6
    // (a body flush with its pill's side hangs straight from it instead)
    readonly property real bodyY: neckY + (!merged && centred ? dropGap : 0)

    readonly property real targetH: root.open ? menuColumn.implicitHeight + 16 : 0

    // Height of the body on screen: the liquid's, capped at the content
    readonly property real shownH: Math.max(0, Math.min(goo.y + goo.h - bodyY, fullH))

    // ── GOO ───────────────────────────────────────────────────────────────────
    // The body is liquid (BarGoo), moving as in the approved mockup: a drop grows
    // out of the pill (merged: out of the bar under it), hanging on a neck, then
    // spreads into the body with an overshoot; closing runs that backwards, so
    // the body drains back into the pill. `gooP` is the progress, 0 → 1, and
    // `fullH` the body's height, which morphs when the content resizes.
    property real gooP:  0
    property real fullH: 0
    Behavior on fullH { enabled: !root._instant && !root.resizing && root.gooP > 0; NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
    onTargetHChanged: if (targetH > 0) fullH = targetH

    NumberAnimation { id: gooAnim; target: root; property: "gooP" }
    function gooTo(v) {
        gooAnim.stop()
        const dist = Math.abs(v - root.gooP)
        if (root._instant || dist < 0.001) { root.gooP = v; return }
        // Mockup timing: open 560 ms linear (the shape eases itself), close
        // 640 ms InOutCubic; a reversal mid-way takes the remaining share
        const opening = v > root.gooP
        gooAnim.to          = v
        gooAnim.duration    = (opening ? 560 : 640) * dist
        gooAnim.easing.type = opening ? Easing.Linear : Easing.InOutCubic
        gooAnim.start()
    }
    onOpenChanged: {
        // Reopened while still shown, so isVisible doesn't change: claim here
        const reopened = root.open && (root.sinking || root.gooP > 0.001)
        if (root.sinking) {
            if (!root.open) return   // the sink runs the close
            // Back on its pill before the bead was absorbed: drip anew
            root.cancelSink()
        }
        if (reopened && root.overlay && root.overlay.activeMenu !== root) root.claim()
        gooTo(open ? 1 : 0)
    }
    onMergedChanged: { _instant = true; fullH = targetH; gooTo(open ? 1 : 0); _instant = false }

    readonly property real dropR: 22   // the drop's full radius (mockup)
    readonly property real dropCx: isNaN(dropX) ? pill.x + pill.width / 2 : dropX
    readonly property rect target: Qt.rect(bodyX, bodyY, menuW, fullH)

    // The shape at the current progress (window coordinates), see GooShape
    readonly property var goo: sinking && bead ? Goo.lerp(sinkFrom, bead, sinkP)
                                       : Goo.shape(gooP, dropCx, neckY, 0, 1, dropR, target, cornerR)

    // Everywhere the shape can reach while open, the pill included (BarGoo sizes
    // its area by it)
    readonly property var gooReach: {
        if (sinking && bead) {
            const a = sinkFrom, b = bead
            const x0 = Math.min(a.x, b.x, pill.x), x1 = Math.max(a.x + a.w, b.x + b.w, pill.x + pill.width)
            return { x: x0, y: 0, width: x1 - x0, height: Math.max(a.y + a.h, b.y + b.h) }
        }
        const r = Goo.reach(dropCx, neckY, dropR, target)
        const x0 = Math.min(r.x, pill.x), x1 = Math.max(r.x + r.width, pill.x + pill.width)
        return { x: x0, y: 0, width: x1 - x0, height: r.y + r.height }
    }

    // ── SINK ──────────────────────────────────────────────────────────────────
    // Another menu opening while this one is shown (`sinks`) absorbs it, as in
    // the approved mockup: the body closes at once, slides along the bar edge
    // into the new body while shrinking to a bead, and is swallowed there
    // (640 ms InOutCubic), instead of draining back into its pill. Apart, the
    // bead crosses the gap hanging from the bar. A plain close still drains.
    property var  sinkTarget: null    // the menu absorbing this body
    property var  sinkFrom:   null    // the shape when the sink began
    property real sinkP:      0
    readonly property bool sinking: sinkTarget !== null

    // Where the bead ends: 40 px into the new body from its near end, as seen
    // from where this body was
    readonly property var bead: {
        const n = sinkTarget
        if (!n || !sinkFrom) return null
        const lo = n.bodyX + 40, hi = Math.max(lo, n.bodyX + n.menuW - 84)
        const x = Math.max(lo, Math.min(hi, sinkFrom.x + sinkFrom.w / 2 - 22))
        return { x: x, y: n.bodyY, w: 44, h: 44, r: 22, fill: 1 }
    }

    NumberAnimation {
        id: sinkAnim
        target: root; property: "sinkP"
        from: 0; to: 1
        duration: 640
        easing.type: Easing.InOutCubic
        onFinished: root.cancelSink()
    }

    // Closes first: an owner that keeps the menu open (the workspace preview,
    // still hovered) keeps it as it is, and one with nothing shown yet just goes
    function sinkInto(next) {
        root.requestClose()
        if (root.open || root.goo.w <= 0) return
        gooAnim.stop()
        root.sinkFrom   = Object.assign({}, root.goo)
        root.sinkP      = 0
        root.sinkTarget = next
        sinkAnim.restart()
    }
    // The bead is gone (or the menu reopened): back to the plain, closed shape
    function cancelSink() {
        sinkAnim.stop()
        root.gooP       = 0
        root.sinkTarget = null
        root.sinkFrom   = null
    }

    // ── BODY ──────────────────────────────────────────────────────────────────
    // Input area and hover tracking. The Bar's mask takes `gapArea` and
    // `bodyArea`, so only the shapes take input: the bar beside the pill and the
    // corners around the body stay click-through. The content is a child of the
    // body: rows and buttons with hover-enabled MouseAreas would otherwise take
    // the hover away from a sibling and close the menu under the pointer.
    // A body hanging below its neck (`dropGap`) also takes the strip between
    // them, as wide as the pill (bridging to the body when they don't overlap),
    // so the way back to the pill keeps it open.
    readonly property real gapH:   bodyY - neckY
    readonly property real gapX0:  Math.min(pill.x, bodyX + menuW)
    readonly property real gapX1:  Math.max(pill.x + pill.width, bodyX)
    readonly property bool menuHovered: gapHover.hovered || bodyHover.hovered
    readonly property alias gapArea:  gapArea
    readonly property alias bodyArea: bodyArea
    onMenuHoveredChanged: menuHovered ? cancelClose() : (closeOnLeave && scheduleClose())

    // Mask items sit directly in root: a Region follows only its own item's
    // geometry, not a moving parent's
    Item {
        id: gapArea
        x:      root.gapX0
        y:      root.neckY
        width:  root.gapH > 0 ? root.gapX1 - root.gapX0 : 0
        height: root.shownH > 0 ? root.gapH : 0

        HoverHandler {
            id: gapHover
            enabled: root.open
        }
    }

    // The body as far as it is shown (mask only)
    Item {
        id: bodyArea
        x:      root.bodyX
        y:      root.bodyY
        width:  root.menuW
        height: root.shownH
    }

    Item {
        id: hitArea
        x:      root.gapH > 0 ? Math.min(root.gapX0, root.bodyX) : root.bodyX
        y:      root.neckY
        width:  (root.gapH > 0 ? Math.max(root.gapX1, root.bodyX + root.menuW) : root.bodyX + root.menuW) - x
        height: root.shownH > 0 ? root.gapH + root.shownH : 0
        clip:   true

        // The body itself (`bodyHover`: the pointer has been in it, not just
        // in the strip above)
        Item {
            x:      root.bodyX - hitArea.x
            y:      root.gapH
            width:  root.menuW
            height: root.fullH

            HoverHandler {
                id: bodyHover
                enabled: root.open
            }

            ColumnLayout {
                id: menuColumn
                y:       8
                x:       8
                width:   parent.width - 16
                spacing: 4
                // Closing, the rows fade out but take no more clicks or hovers (one
                // could open a submenu); input passes to whatever lies beneath
                enabled: root.open
                // It shows once the drop has spread most of the way
                opacity: root.open && root.gooP >= 0.55 ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }
        }
    }
}
