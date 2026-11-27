import QtQuick
import "../../theme.js" as Theme
import "../../utils"

// Sheet — a popup coming down from the top edge. In the merged bar styles it is
// liquid: a body fused with the bar, drawn by the bar's BarGoo from `bodies`
// (round-3 mockup C). With pills it is a separate card sliding down under the
// bar (mockup B). Either way its leading edge comes down evenly, straight across
// the whole width, settling with a slight overshoot. Children fill the content
// area, which is the same size in both.

Item {
    id: root

    default property alias content: area.data

    property bool shown:      false
    property bool merged:     true
    property real barH:       40
    property real sheetW:     0
    property real sheetH:     0       // merged: from the top edge, bar strip included
    property real padTop:     0       // merged: where the content starts (under the bar)
    property real cardPadTop: 0       // pills: the content's top inset in the card
    property int  openMs:     620
    readonly property real settle: 0.6   // OutBack overshoot on opening

    readonly property real cardH: sheetH - padTop + cardPadTop
    readonly property real cardY: barH + 12
    // Drawn at all (folding away counts)
    readonly property bool active: h > 0.5 || p > 0.001
    // Takes input only while shown, not while folding away
    readonly property Item hitItem: !shown ? null : merged ? clipBox : card

    x:      Math.round(((parent ? parent.width : 0) - sheetW) / 2)
    width:  sheetW
    height: merged ? sheetH : cardY + cardH

    // ── MOTION ────────────────────────────────────────────────────────────────
    // Merged: the height drops, the content fades in once it is mostly down;
    // closing fades it at once and pulls up 60 ms later (560 ms InOutCubic).
    // Pills: the card slides down 460 ms, back up 380 ms OutCubic. Both open
    // with the same subtle OutBack (`settle`), no drops or bulges (user: drips
    // read as uneven stripes). A reversal takes the remaining share.
    property real h: 0   // merged: current height
    property real c: 0   // merged: content opacity
    property real p: 0   // pills: 0 above the screen, 1 in place

    SequentialAnimation {
        id: hAnim
        PauseAnimation  { id: hPause }
        NumberAnimation { id: hNum; target: root; property: "h" }
    }
    SequentialAnimation {
        id: cAnim
        PauseAnimation  { id: cPause }
        NumberAnimation { id: cNum; target: root; property: "c"; easing.type: Easing.OutQuad }
    }
    NumberAnimation { id: pAnim; target: root; property: "p" }

    function run() {
        hAnim.stop(); cAnim.stop(); pAnim.stop()
        if (root.merged) {
            root.p = 0
            const to = root.shown ? root.sheetH : 0
            const share = root.sheetH > 0 ? Math.abs(to - root.h) / root.sheetH : 0
            hPause.duration = root.shown ? 0 : 60
            hNum.to = to
            hNum.duration = Math.max(1, (root.shown ? root.openMs : 560) * share)
            hNum.easing.type = root.shown ? Easing.OutBack : Easing.InOutCubic
            hNum.easing.overshoot = root.settle
            cPause.duration = root.shown ? 400 * share : 0
            cNum.to = root.shown ? 1 : 0
            cNum.duration = root.shown ? 240 : 120
            hAnim.start(); cAnim.start()
        } else {
            root.h = 0; root.c = 0
            const to = root.shown ? 1 : 0
            pAnim.to = to
            pAnim.duration = Math.max(1, (root.shown ? 460 : 380) * Math.abs(to - root.p))
            pAnim.easing.type = root.shown ? Easing.OutBack : Easing.OutCubic
            pAnim.easing.overshoot = root.settle
            pAnim.start()
        }
    }
    onShownChanged:  run()
    onMergedChanged: run()

    // ── LIQUID BODY ───────────────────────────────────────────────────────────
    // For BarGoo: the sheet hanging from the top edge, its top corners squared
    // there by BarGoo's corner fill, so it fuses with the bar on fillets
    readonly property rect reach: Qt.rect(x, 0, sheetW, sheetH + 40)
    readonly property var bodies: !merged || h <= 0.5 ? [] : [{
        isVisible: true, open: shown, fromBar: false, sinking: false, gooReach: reach,
        goo: { x: x, y: 0, w: sheetW, h: h, r: Theme.radiusOuter, fill: 1 }
    }]

    // ── CONTAINERS ────────────────────────────────────────────────────────────
    // Merged: the content is uncovered as the body drops (BarGoo draws the fill)
    Item {
        id: clipBox
        visible: root.merged && root.h > 0.5
        width:   root.sheetW
        height:  root.h
        clip:    true
        opacity: root.c
    }

    // Pills: a plain surface card
    Rectangle {
        id: card
        visible:      !root.merged && root.p > 0.001
        y:            root.cardY - (1 - root.p) * (root.cardY + root.cardH + 8)
        width:        root.sheetW
        height:       root.cardH
        radius:       Theme.radiusOuter
        color:        Colors.bg
        border.width: 1
        border.color: Theme.border
        clip:         true
    }

    Item {
        id: area
        parent: root.merged ? clipBox : card
        y:      root.merged ? root.padTop : root.cardPadTop
        width:  root.sheetW
        height: root.sheetH - root.padTop
    }
}
