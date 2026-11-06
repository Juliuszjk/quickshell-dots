import QtQuick
import Qt5Compat.GraphicalEffects
import "../../../theme.js" as Theme

// Card — one carousel slot. Slots form a ring: slot k shows the wallpaper whose
// virtual index is ≡ k (mod slot count) and lies nearest the carousel position,
// so a step re-fills only the slot that wraps from one end to the other, and
// every other slot keeps its loaded picture.

Item {
    id: root

    required property int      index
    required property Carousel carousel

    readonly property int  slots: carousel.slots
    readonly property int  reach: (slots - 1) / 2
    readonly property int  base:  Math.round(carousel.pos) - reach
    // Virtual index this slot shows (unbounded while looping)
    readonly property int  v:     base + ((index - base) % slots + slots) % slots
    readonly property real d:     v - carousel.pos
    readonly property real dist:  Math.abs(d)
    readonly property int  count: carousel.results.length
    readonly property var  entry: count > 0 && (carousel.looping || (v >= 0 && v < count))
                                  ? carousel.results[(v % count + count) % count] : null

    // Opacity by distance from the centre, interpolated between whole steps
    readonly property var fadeSteps: [1, 0.9, 0.75, 0.6, 0.45, 0.3, 0.15, 0]
    function fadeAt(a) {
        const i = Math.min(Math.floor(a), fadeSteps.length - 1)
        const j = Math.min(i + 1, fadeSteps.length - 1)
        return fadeSteps[i] + (fadeSteps[j] - fadeSteps[i]) * (a - i)
    }

    // Width eases from the selected size to the side size over the first step;
    // centres keep a constant gap between neighbours at every position
    readonly property int  bigW:  carousel.cardW
    readonly property int  sideW: carousel.sideW
    readonly property int  gap:   carousel.gap
    readonly property real step1: bigW / 2 + gap + sideW / 2
    readonly property real offset: Math.sign(d) * (dist <= 1 ? dist * step1
                                                            : step1 + (dist - 1) * (sideW + gap))

    visible: entry !== null && opacity > 0
    width:   dist >= 1 ? sideW : sideW + (bigW - sideW) * (1 - dist)
    height:  carousel.cardH
    x:       carousel.width / 2 + offset - width / 2
    y:       (carousel.height - height) / 2
    z:       100 - Math.round(dist * 10)
    opacity: fadeAt(dist)

    readonly property real selectedness: Math.max(0, 1 - dist * 2)

    // Outline of the selected card, a little off its edge
    Rectangle {
        readonly property int off: 6
        anchors { fill: parent; margins: -(off + border.width) }
        radius:       Theme.radiusOuter + off + border.width
        color:        "transparent"
        border.width: 4
        border.color: root.carousel.pc.accent
        opacity:      root.selectedness
    }

    Rectangle { id: mask; anchors.fill: parent; radius: Theme.radiusOuter; visible: false }

    Item {
        anchors.fill:  parent
        layer.enabled: true
        layer.effect:  OpacityMask { maskSource: mask }

        Rectangle { anchors.fill: parent; color: root.carousel.pc.bgItem }

        Image {
            anchors.fill: parent
            source:       root.entry ? "file://" + root.entry.thumb : ""
            sourceSize:   Qt.size(root.bigW, root.carousel.cardH)
            fillMode:     Image.PreserveAspectCrop
            asynchronous: true
        }

        // Side cards sit back: a black veil over the photo, gone on the selected one
        Rectangle {
            anchors.fill: parent
            color:        "black"
            opacity:      0.3 * (1 - root.selectedness)
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        onClicked: {
            if (root.dist < 0.5) root.carousel.activated()
            else                 root.carousel.picked(root.v)
        }
    }
}
