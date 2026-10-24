import QtQuick
import "../../../services" as Svc

// PopupFeed — a popup view's own copy of NotificationService.popupModel. A popup
// the service drops stays here, flagged `leaving`, until the view has animated
// it out and calls finish(uid); popups dropped together get staggered
// `leaveDelay`s. `live` lists the uids still on screen, newest first. Inactive,
// it holds nothing (only one popup view counts down at a time).

Item {
    id: root

    property bool active: true

    readonly property alias cards: cards
    property var live: []

    property int _uid: 0

    ListModel { id: cards }

    onActiveChanged: {
        if (active) { sync(); return }
        cards.clear()
        root.live = []
    }
    Component.onCompleted: sync()

    Connections {
        target: Svc.NotificationService.popupModel
        function onRowsInserted() { Qt.callLater(root.sync) }
        function onRowsRemoved()  { Qt.callLater(root.sync) }
        function onDataChanged()  { Qt.callLater(root.sync) }
        function onModelReset()   { Qt.callLater(root.sync) }
    }

    function indexOf(key, value, liveOnly) {
        for (let i = 0; i < cards.count; i++) {
            const c = cards.get(i)
            if (c[key] === value && !(liveOnly && c.leaving)) return i
        }
        return -1
    }

    function sync() {
        if (!root.active) return
        const src = Svc.NotificationService.popupModel
        const ids = []
        for (let i = 0; i < src.count; i++) ids.push(src.get(i).notifId)

        let k = 0
        for (let i = 0; i < cards.count; i++) {
            const c = cards.get(i)
            if (c.leaving || ids.includes(c.notifId)) continue
            cards.setProperty(i, "leaveDelay", 60 * k++)
            cards.setProperty(i, "leaving", true)
        }

        // Oldest first, each new one on top; a replaced notification keeps its card
        for (let j = src.count - 1; j >= 0; j--) {
            const e = src.get(j)
            const row = { notifId: e.notifId, app: e.app, summary: e.summary, body: e.body,
                          urgency: e.urgency, image: e.image, actions: e.actions }
            const i = root.indexOf("notifId", e.notifId, true)
            if (i < 0) {
                row.uid = ++root._uid
                row.leaving = false
                row.leaveDelay = 0
                cards.insert(0, row)
                continue
            }
            const c = cards.get(i)
            if (c.summary !== row.summary || c.body !== row.body || c.app !== row.app
                || c.image !== row.image || c.actions !== row.actions || c.urgency !== row.urgency)
                cards.set(i, row)
        }
        root.updateLive()
    }

    function updateLive() {
        const l = []
        for (let i = 0; i < cards.count; i++) {
            const c = cards.get(i)
            if (!c.leaving) l.push(c.uid)
        }
        root.live = l
    }

    function finish(uid) {
        const i = root.indexOf("uid", uid, false)
        if (i >= 0) cards.remove(i)
    }
}
