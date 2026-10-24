import QtQuick
import ".."

// Content — the pills-style popup stack: the newest three cards in a column,
// older ones tucked behind the third as a deck (their countdown waits). Cards
// position themselves from `slots`, which this recomputes when the feed or a
// card's height changes.

Item {
    id: root

    property bool active: true

    readonly property int cardW:    340
    readonly property int edgeGap:  10    // from the screen edge
    readonly property int gap:      8
    readonly property int maxShown: 3
    readonly property int deckStep: 9     // how far each deck card peeks out
    readonly property int topPad:   8     // room above the first card for the critical glow

    readonly property alias feed: feed
    property var  heights:  ({})
    property var  slots:    ({})
    property real contentH: 0

    implicitWidth: cardW + edgeGap + 30   // room for the unroll's overshoot

    PopupFeed {
        id: feed
        active: root.active
        onLiveChanged: root.relayout()
    }

    function setHeight(uid, h) {
        if (root.heights[uid] === h) return
        root.heights[uid] = h
        root.relayout()
    }

    function finish(uid) {
        delete root.heights[uid]
        feed.finish(uid)
    }

    function relayout() {
        const live = feed.live, s = {}
        let y = root.topPad, bottom = 0
        for (let i = 0; i < live.length; i++) {
            const u = live[i], h = root.heights[u] ?? 72
            if (i < root.maxShown) {
                s[u] = { y: y, h: h, dep: 0, idx: i }
                bottom = y + h
                y += h + root.gap
            } else {
                const top = s[live[root.maxShown - 1]], dep = Math.min(i - root.maxShown + 1, 3)
                s[u] = { y: top.y + dep * root.deckStep, h: top.h, dep: dep, idx: i }
                bottom = Math.max(bottom, top.y + top.h + Math.min(dep, 2) * root.deckStep)
            }
        }
        root.slots = s
        root.contentH = bottom
    }

    Repeater {
        model: feed.cards
        delegate: PopupNotification { stack: root }
    }
}
