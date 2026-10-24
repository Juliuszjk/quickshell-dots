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
//   • Manages DND mode, unread counts, and time-ago labels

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

    readonly property var timeConfig: ({
        refreshInterval: 30000,
        thresholds: [
            { limit: 60,    fmt: function(d) { return "just now" } },
            { limit: 3600,  fmt: function(d) { return Math.floor(d / 60) + "m ago" } },
            { limit: 86400, fmt: function(d) { return Math.floor(d / 3600) + "h ago" } }
        ],
        fallback: "earlier"
    })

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
        // Closed by the app: the object goes away, the history entry stays
        notif.closed.connect(() => root._forget(nid, notif))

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
        return Icons.forApp(appName, root.misc.fallbackIcon)
    }

    function timeAgo(ms) {
        const diff  = Math.floor((Date.now() - ms) / 1000)
        for (let i = 0; i < root.timeConfig.thresholds.length; i++) {
            if (diff < root.timeConfig.thresholds[i].limit) {
                return root.timeConfig.thresholds[i].fmt(diff)
            }
        }
        return root.timeConfig.fallback
    }

    Timer {
        interval:    root.timeConfig.refreshInterval
        running:     true
        repeat:      true
        onTriggered: root.timeRefresh++
    }
}
