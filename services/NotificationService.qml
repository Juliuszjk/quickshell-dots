pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../utils"

// NotificationService — singleton that owns the full notification lifecycle.
//
// Responsibilities:
//   • Receives raw notifications from Quickshell's NotificationServer
//   • Filters OSD noise (volume/brightness popups) from history
//   • Maintains popupModel (live toasts) and historyModel (notification center)
//   • Tracks live C++ notification objects to allow action invocation, and closes
//     them on the server once they leave both models (apps waiting on an action
//     or on the close, like `notify-send -A`, get their answer)
//   • Manages DND mode and unread counts; ticks timeRefresh so the history's
//     relative times stay current

Singleton {
    id: root

    readonly property var limits: ({
        maxPopups:  5,
        maxHistory: 100
    })

    readonly property var osdConfig: ({
        apps:      ["volume", "brightness", "pamixer", "volumectl", "wpctl", "brightnessctl"],
        summaries: ["mute", "unmute", "switched on", "switched off"]
    })

    readonly property var systemConfig: ({
        apps:           ["notify-send", "bash", "sh", ""],
        defaultName:    "System",
        defaultSummary: "Notification"
    })

    readonly property var misc: ({
        fallbackIcon: "󰋽",
        criticalUrg:  2
    })

    readonly property int timeRefreshMs: 30000

    property bool      dnd:          false
    property ListModel popupModel:   ListModel {}
    property ListModel historyModel: ListModel {}
    property var       _liveRefs:    ({})
    property int       timeRefresh:  0

    readonly property int unreadCount: {
        let n = 0
        for (let i = 0; i < historyModel.count; i++) {
            if (!historyModel.get(i).read) n++
        }
        return n
    }

    NotificationServer {
        id:                    server
        keepOnReload:          true
        actionsSupported:      true
        bodySupported:         true
        bodyMarkupSupported:   false
        imageSupported:        true
        persistenceSupported:  true
        onNotification:        (notif) => root.handleIncoming(notif)
    }

    function isOSD(appName, summary) {
        const a = (appName || "").toLowerCase().trim()
        const s = (summary || "").toLowerCase().trim()
        if (root.osdConfig.apps.includes(a)) return true
        if (s.startsWith("volume") || s.startsWith("brightness") ||
            root.osdConfig.summaries.some(prefix => s.includes(prefix))) return true
        return false
    }

    function handleIncoming(notif) {
        // blueman's AutoConnect plugin announces every reconnect and has no setting
        // to stop it; left untracked, the notification is dropped
        if ((notif.appName || "").toLowerCase().includes("blueman")
                && (notif.body || "").startsWith("Automatically connected to")) return

        const urgency = notif.urgency ?? 1
        const rawApp  = notif.appName || root.systemConfig.defaultName
        let appName   = rawApp

        if (root.systemConfig.apps.includes(appName.toLowerCase())) {
            appName = root.systemConfig.defaultName
        }

        const osd = isOSD(appName, notif.summary)
        // Transient ones are meant for the popup only
        const keep = !osd && !notif.transient

        let acts = []
        try {
            const actCount = notif.actions ? notif.actions.length : 0
            for (let i = 0; i < actCount; i++) {
                const a = notif.actions[i]
                acts.push({ id: a.identifier, label: a.text })
            }
        } catch(e) {
            console.log("handleIncoming: Failed to parse actions: " + e)
        }

        const nid = notif.id

        notif.tracked = true
        let lrefs = root._liveRefs
        lrefs[nid] = notif
        root._liveRefs = lrefs

        const entry = {
            notifId: nid,
            appKey:  appName.toLowerCase().replace(/\s+/g, "_"),
            app:     appName,
            summary: notif.summary || root.systemConfig.defaultSummary,
            body:    notif.body    || "",
            urgency: urgency,
            image:   notif.image   || "",
            actions: JSON.stringify(acts),
            timeMs:  Date.now(),
            read:    false
        }

        // Closed by the app: the object goes away, the history entry stays
        notif.closed.connect(() => { root._forget(nid, notif); root._dropImage(nid, entry.image) })

        if (keep) {
            const histIdx = findInModel(historyModel, "notifId", nid)
            if (histIdx >= 0) historyModel.remove(histIdx)
            historyModel.insert(0, entry)
            while (historyModel.count > root.limits.maxHistory) {
                const old = historyModel.get(historyModel.count - 1).notifId
                historyModel.remove(historyModel.count - 1)
                root._release(old, false)
            }
        }

        if (root.dnd && urgency < root.misc.criticalUrg) { root._release(nid, false); return }
        addPopup(entry)
    }

    // ── SERVER SIDE ───────────────────────────────────────────────────────────
    // Closes a notification on the server once neither the popups nor the history
    // show it: dismissed by the user, or expired when it just went out of view
    function _release(id, dismissed) {
        if (findInModel(popupModel, "notifId", id) >= 0 || findInModel(historyModel, "notifId", id) >= 0) return
        const notif = root._liveRefs[id]
        if (!notif) return
        root._forget(id, notif)
        try { dismissed ? notif.dismiss() : notif.expire() } catch (e) {}
    }

    // Only drops the reference if it still belongs to this object (an id can be reused
    // by a replacing notification)
    function _forget(id, notif) {
        const lrefs = root._liveRefs
        if (lrefs[id] !== notif) return
        delete lrefs[id]
        root._liveRefs = lrefs
    }

    // Image data sent with a notification (image://qsimage/…) lives only as long
    // as its object, so the history entry falls back to the app icon after that
    function _dropImage(id, image) {
        if (!image.startsWith("image://qsimage/")) return
        const idx = findInModel(historyModel, "notifId", id)
        if (idx >= 0 && historyModel.get(idx).image === image) historyModel.setProperty(idx, "image", "")
    }

    function findInModel(model, key, val) {
        for (let i = 0; i < model.count; i++) {
            if (model.get(i)[key] === val) return i
        }
        return -1
    }

    function addPopup(entry) {
        const idx = findInModel(popupModel, "notifId", entry.notifId)
        if (idx >= 0) {
            popupModel.set(idx, entry)
        } else {
            popupModel.insert(0, entry)
            while (popupModel.count > root.limits.maxPopups) {
                const old = popupModel.get(popupModel.count - 1).notifId
                popupModel.remove(popupModel.count - 1)
                root._release(old, false)
            }
        }
    }

    function dismissPopup(id) {
        const idx = findInModel(popupModel, "notifId", id)
        if (idx >= 0) popupModel.remove(idx)
        root._release(id, false)
    }

    function dismissAllPopups() {
        const ids = []
        for (let i = 0; i < popupModel.count; i++) ids.push(popupModel.get(i).notifId)
        popupModel.clear()
        for (const id of ids) root._release(id, false)
    }

    function markRead(id) {
        const idx = findInModel(historyModel, "notifId", id)
        if (idx >= 0) historyModel.setProperty(idx, "read", true)
    }

    function markAllRead() {
        for (let i = 0; i < historyModel.count; i++) {
            historyModel.setProperty(i, "read", true)
        }
    }

    function removeFromHistory(id) {
        const idx = findInModel(historyModel, "notifId", id)
        if (idx >= 0) historyModel.remove(idx)
        const p = findInModel(popupModel, "notifId", id)
        if (p >= 0) popupModel.remove(p)
        root._release(id, true)
    }

    function clearHistory() {
        const ids = Object.keys(root._liveRefs)
        historyModel.clear()
        popupModel.clear()
        for (const id of ids) root._release(Number(id), true)
    }

    function invokeAction(notifId, actionId) {
        const notif = root._liveRefs[notifId]

        if (!notif) {
            console.log("invokeAction: Live reference missing for id=" + notifId)
            removeFromHistory(notifId)
            return
        }

        try {
            const acts = notif.actions
            if (!acts || acts.length === 0) {
                console.log("invokeAction: Actions list empty — app already closed it. Removing.")
                removeFromHistory(notifId)
                return
            }

            let invoked = false
            for (let i = 0; i < acts.length; i++) {
                const action = acts[i]
                if (action.identifier === actionId) {
                    if (typeof action.invoke === "function") {
                        action.invoke()
                        invoked = true
                        // Done with it, unless the app asked to keep it around
                        if (!notif.resident) removeFromHistory(notifId)
                    }
                    break
                }
            }

            if (!invoked) {
                console.log("invokeAction: Action " + actionId + " not found. Removing.")
                removeFromHistory(notifId)
            }
        } catch(e) {
            console.log("invokeAction: C++ object dead. Removing from history.")
            removeFromHistory(notifId)
        }
    }

    function appIconGlyph(appName) {
        return Icons.forApp(appName, root.misc.fallbackIcon, true)
    }

    Timer {
        interval:    root.timeRefreshMs
        running:     true
        repeat:      true
        onTriggered: root.timeRefresh++
    }
}
