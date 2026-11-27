import QtQuick
import "../../../services" as Svc
import "../../../theme.js" as Theme

// TabGoo — the liquid neck between the bar's two title tabs while TitleCenter
// splits or joins them (shaders/tabgoo.frag): the notch between them rises from
// below, the neck thins and breaks as they move apart, and they fuse again from
// the top when they slide back together. The tabs themselves stay drawn by
// BarBackground (pills: by TitleCenter); this adds only the coverage between
// them. It exists only during those moves, over just the tabs' span.

Item {
    id: root

    property bool  active:     false
    property Item  background: null   // BarBackground (merged styles)
    property color color
    property var   rects:      []     // the halves in window px: [{ x, y, w, h }]

    readonly property bool merged: Svc.BarStyle.merged
    readonly property bool framed: Svc.BarStyle.frame
    readonly property real kWall:  framed ? Theme.radiusOuter - Svc.BarStyle.frameW : Theme.radiusOuter
    readonly property real kMid:   merged ? Theme.radiusOuter : Theme.radiusInner

    // Snapped to 64 px, so the texture of the bar under it is reallocated only
    // now and then while the tabs move
    readonly property rect area: {
        if (rects.length < 2) return Qt.rect(0, 0, 0, 0)
        const s = 64, m = 2 * kWall
        const x0 = Math.max(0, Math.floor((Math.min(...rects.map(r => r.x)) - m) / s) * s)
        const x1 = Math.min(width, Math.ceil((Math.max(...rects.map(r => r.x + r.w)) + m) / s) * s)
        return Qt.rect(x0, 0, x1 - x0, Svc.BarStyle.barH + 16)
    }

    function slot(i) {
        const r = rects[i]
        if (!r) return Qt.rect(0, 0, 0, 0)
        // Merged: the block runs on above the top edge, so only its bottom is round
        return merged ? Qt.rect(r.x, r.y - 30, r.w, r.h + 30) : Qt.rect(r.x, r.y, r.w, r.h)
    }

    Loader {
        active: root.active && root.rects.length === 2 && (root.background !== null || !root.merged)
        sourceComponent: ShaderEffect {
            x:      root.area.x
            y:      root.area.y
            width:  root.area.width
            height: root.area.height

            property rect  box:       root.area
            property color fill:      Qt.alpha(root.color, 1)
            property real  alpha:     root.color.a
            property real  kWall:     root.kWall
            property real  kMid:      root.kMid
            property real  barRadius: Theme.radiusInner
            property real  wallY:     root.framed ? Svc.BarStyle.frameW : 0
            property real  useBar:    root.merged ? 1 : 0
            property rect  half0:     root.slot(0)
            property rect  half1:     root.slot(1)
            property var   bar:       barSource

            ShaderEffectSource {
                id: barSource
                width: 0; height: 0
                sourceItem: root.merged ? root.background : null
                sourceRect: root.area
                hideSource: false
                live:       root.merged
            }

            fragmentShader: Qt.resolvedUrl("../shaders/tabgoo.frag.qsb")
        }
    }
}
