import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../../theme.js" as Theme
import "../../../utils"

// BarDropdownMenu — shared shell of the bar's dropdowns (Wi-Fi, Bluetooth, tray).
// It lives in the bar's own layer surface (reparented to `overlay`, below the
// pills) instead of a separate popup window, so Hyprland blurs it in the same
// pass as the bar, and it draws the pill and the menu as one shape: the pill's
// sides run into the body through concave fillets. Closed, the shape is exactly
// the pill, so the owner hides its own pill background while `isVisible` and
// nothing changes on screen. Content goes into a column inside the body.
// In the merged bar styles (overlay.merged) the body hangs from the bar's bottom
// edge instead, and BarBackground draws `bodyPath` as part of its own shape.

Item {
    id: root

    // ── API ───────────────────────────────────────────────────────────────────
    property Item  overlay:     null   // Bar's menu layer: full-window item below the pills
    property Item  anchorItem:  null   // the pill
    property var   triggerItem: null   // non-null while the menu should be open
    property int   minMenuW:    280
    property bool  canClose:    true
    property bool  wantsKeyboard: false   // a text field is shown: the bar takes the keyboard
    property color menuBgColor: Colors.bg

    readonly property bool open: triggerItem !== null
    default property alias content: menuColumn.data

    readonly property bool  isVisible: anchorItem !== null && (open || bodyH > 0.5)
    readonly property alias menuHover: menuHover
    readonly property alias hitArea:   hitArea

    signal requestClose()

    parent:  overlay
    anchors.fill: parent
    visible: isVisible

    onIsVisibleChanged: {
        if (!root.overlay) return
        if (root.isVisible) {
            const prev = root.overlay.activeMenu
            if (prev && prev !== root && prev.isVisible && prev.anchorItem === root.anchorItem)
                root.takeOver(prev)
            root.overlay.activeMenu = root
            root.updateGeometry()
        } else {
            root._instant = false
            // Another menu may still be shown (opened while this one was), so
            // hand it the input mask instead of dropping it
            if (root.overlay.activeMenu === root)
                root.overlay.activeMenu = Array.from(root.overlay.children)
                    .find(m => m !== root && m.isVisible && m.hitArea !== undefined) ?? null
        }
    }

    // Two menus on one pill (Wi-Fi, Bluetooth) would overlap half-transparent
    // while one folds and the other unfolds, so the new one starts at the old
    // one's height and morphs from there, and the old one disappears at once
    // (it may not have closed yet, so it stays instant until it's hidden)
    property bool _instant: false
    function takeOver(prev) {
        root._instant = true
        root.bodyH    = prev.bodyH
        root._instant = false
        root.bodyH    = Qt.binding(() => root.targetH)

        prev._instant = true
        prev.bodyH    = Qt.binding(() => prev.targetH)
    }

    // ── CLOSING ───────────────────────────────────────────────────────────────
    Timer {
        id: closeTimer
        interval: 350
        onTriggered: if (!menuHover.hovered && root.canClose) root.requestClose()
    }

    function scheduleClose() { if (!menuHover.hovered && root.canClose) closeTimer.restart() }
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

    readonly property real pillR:   pill.height / 2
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
    readonly property real clampedX: Math.max(edgeL + root.margin, Math.min(pill.x, edgeR - root.margin - fitW))
    readonly property bool snapL: merged && clampedX <= edgeL + root.margin + 0.5
    readonly property bool snapR: merged && !snapL && clampedX + menuW >= edgeR - root.margin - 0.5
    // A body this close to the right block's inner edge has no bar above its
    // left fillet, so it lines up with the block and its side runs into it
    readonly property real blockL: merged ? overlay.blockL : 0
    readonly property bool snapB:  merged && !snapL && Math.abs(clampedX - blockL) < fillet + cornerR
    readonly property real bodyX: snapL ? edgeL : (snapR ? edgeR - menuW : (snapB ? blockL : clampedX))
    readonly property real neckY: merged ? overlay.edgeY : pill.y + pill.height

    readonly property real targetH: root.open ? menuColumn.implicitHeight + (isCompact && !merged ? fillet + 12 : 16) : 0
    property real bodyH: targetH
    Behavior on bodyH { enabled: !root._instant; NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    // ── SHAPE ─────────────────────────────────────────────────────────────────
    // SVG path: the pill as a stadium, plus (while open) the neck + body. Both
    // subpaths run clockwise, so with a winding fill their overlap paints once
    // and the shape has one uniform alpha.
    function shapePath() {
        const px = pill.x, py = pill.y, pw = pill.width, ph = pill.height, R = pillR
        const pr = px + pw
        let d = "M " + px + " " + (py + R)
              + " A " + R + " " + R + " 0 0 1 " + (px + R) + " " + py
              + " L " + (pr - R) + " " + py
              + " A " + R + " " + R + " 0 0 1 " + pr + " " + (py + R)
              + " A " + R + " " + R + " 0 0 1 " + (pr - R) + " " + (py + ph)
              + " L " + (px + R) + " " + (py + ph)
              + " A " + R + " " + R + " 0 0 1 " + px + " " + (py + R) + " Z"

        const h = root.bodyH
        if (h < 0.5) return d

        // Radii grow with the body so the shape morphs smoothly out of the pill
        const by  = neckY
        const bx  = bodyX, br = bodyX + menuW, bb = by + h
        const top = Math.min(R, h)                        // the neck starts inside the pill
        const fR  = Math.min(fillet, h / 2)               // right fillet
        const fL  = Math.min(fillet, h / 2)               // left fillet
        const extR = br - pr > 1                          // body wider than the pill on the right
        const extL = px - bx > 1                          // ... or on the left
        const bodyTop = by + (extR || extL ? Math.max(fR, fL) : 0)
        const cR = Math.max(0, Math.min(cornerR, (bb - bodyTop) / 2))

        d += " M " + px + " " + (by - top)
           + " L " + pr + " " + (by - top)
        if (extR) {
            const f = Math.min(fR, br - pr)
            d += " L " + pr + " " + by
               + " A " + f + " " + f + " 0 0 0 " + (pr + f) + " " + (by + f)
               + " L " + (br - cR) + " " + (by + f)
               + " A " + cR + " " + cR + " 0 0 1 " + br + " " + (by + f + cR)
        } else {
            d += " L " + br + " " + by
        }
        d += " L " + br + " " + (bb - cR)
           + " A " + cR + " " + cR + " 0 0 1 " + (br - cR) + " " + bb
           + " L " + (bx + cR) + " " + bb
           + " A " + cR + " " + cR + " 0 0 1 " + bx + " " + (bb - cR)
        if (extL) {
            const f = Math.min(fL, px - bx)
            d += " L " + bx + " " + (by + f + cR)
               + " A " + cR + " " + cR + " 0 0 1 " + (bx + cR) + " " + (by + f)
               + " L " + (px - f) + " " + (by + f)
               + " A " + f + " " + f + " 0 0 0 " + px + " " + by
        } else {
            d += " L " + bx + " " + by
        }
        d += " L " + px + " " + (by - top) + " Z"
        return d
    }

    // Merged: just the body, hanging from the bar's edge through inverted corners
    // (or running into the screen side when snapped); clockwise like the pill
    readonly property string bodyPath: {
        const h = root.bodyH
        if (!merged || h < 0.5) return ""
        const by = neckY, bx = bodyX, br = bodyX + menuW, bb = by + h
        const f  = Math.min(fillet, h / 2)
        const cR = Math.min(cornerR, h / 2)
        const A  = (r, s, x, y) => ` A ${r} ${r} 0 0 ${s} ${x} ${y}`

        // Snapped left and wider than the left block, the block's side runs into
        // the body's top through a concave fillet (the top starts inside the
        // block to cover its convex corner); flush with it (menuW), the sides
        // line up; narrower, the inverted corner stays under the block's flat bottom
        const lb    = blockR
        const wideL = snapL && br > lb - 0.5
        const fc    = Math.max(0, Math.min(f, br - lb))
        const cc    = Math.max(0, Math.min(cR, br - lb - fc))
        const fn    = snapL ? Math.min(f, Math.max(0, lb - cornerR - br)) : f

        // Snapped to the block, the top starts inside it to cover its convex corner
        const tr = snapR ? br : br + fn
        let d = wideL ? ` M ${bx} ${by - cR} L ${lb} ${by - cR} L ${lb} ${by - fc}` + A(fc, 0, lb + fc, by)
                        + ` L ${br - cc} ${by}` + A(cc, 1, br, by + cc)
              : snapB ? ` M ${bx} ${by - cR} L ${tr} ${by - cR} L ${tr} ${by}`
                      : ` M ${snapL ? bx : bx - f} ${by} L ${tr} ${by}`
        d += wideL ? ` L ${br} ${bb - cR}` + A(cR, 1, br - cR, bb)
           : snapR ? ` L ${br} ${bb + f}` + A(f, 0, br - f, bb)
                   : A(fn, 0, br, by + fn) + ` L ${br} ${bb - cR}` + A(cR, 1, br - cR, bb)
        d += snapL ? ` L ${bx + f} ${bb}` + A(f, 0, bx, bb + f) + ` L ${bx} ${wideL ? by - cR : by}`
           : snapB ? ` L ${bx + cR} ${bb}` + A(cR, 1, bx, bb - cR)
                   : ` L ${bx + cR} ${bb}` + A(cR, 1, bx, bb - cR) + ` L ${bx} ${by + f}` + A(f, 0, bx - f, by)
        return d + " Z"
    }

    // GeometryRenderer: the CurveRenderer drew the pill subpath but dropped the
    // overlapping body subpath
    Shape {
        visible: !root.merged
        anchors.fill: parent
        preferredRendererType: Shape.GeometryRenderer
        antialiasing: true

        ShapePath {
            fillColor:   root.menuBgColor
            strokeColor: "transparent"
            fillRule:    ShapePath.WindingFill

            PathSvg { path: root.shapePath() }
        }
    }

    // ── BODY ──────────────────────────────────────────────────────────────────
    // Input area (the Bar adds it to its mask) and hover tracking. The content is
    // its child: rows and buttons with hover-enabled MouseAreas would otherwise
    // take the hover away from a sibling and close the menu under the pointer.
    Item {
        id: hitArea
        x:      root.bodyX
        y:      root.neckY
        width:  root.menuW
        height: root.bodyH
        clip:   true

        HoverHandler {
            id: menuHover
            enabled: root.open
            onHoveredChanged: hovered ? root.cancelClose() : root.scheduleClose()
        }

        ColumnLayout {
            id: menuColumn
            y:       root.isCompact && !root.merged ? root.fillet + 4 : 8
            x:       8
            width:   parent.width - 16
            spacing: 4
            opacity: root.open ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
    }
}
