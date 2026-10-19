pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// NotificationService — singleton that owns the full notification lifecycle.
//
// Responsibilities:
//   • Receives raw notifications from Quickshell's NotificationServer
//   • Filters OSD noise (volume/brightness popups) from history
//   • Maintains popupModel (live toasts) and historyModel (notification center)
//   • Groups history entries by app for the notification center
//   • Tracks live C++ notification objects to allow action invocation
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

    readonly property var iconMap: [
        { keys: ["screenshot", "swappy", "flameshot"], icon: "󰹑" },
        { keys: ["spotify"],                           icon: "" },
        { keys: ["discord", "vesktop"],                icon: "󰙯" },
        { keys: ["telegram"],                          icon: "" },
        { keys: ["firefox"],                           icon: "󰈹" },
        { keys: ["vivaldi", "chromium"],               icon: "" },
        { keys: ["battery", "upower"],                 icon: "󰁹" },
        { keys: ["network", "nm-applet"],              icon: "󰤨" },
        { keys: ["bluetooth"],                         icon: "󰂯" },
        { keys: ["kdeconnect"],                        icon: "󰄗" },
        { keys: ["mail", "thunderbird"],               icon: "󰇰" },
        { keys: ["noted", "notesnook"],                icon: "󰠮" }
    ]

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
    property var       _groupExpanded: ({})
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

        if (!osd) {
            const histIdx = findInModel(historyModel, "notifId", nid)
            if (histIdx >= 0) historyModel.remove(histIdx)
            historyModel.insert(0, entry)
            while (historyModel.count > root.limits.maxHistory) {
                historyModel.remove(historyModel.count - 1)
            }
        }

        if (root.dnd && urgency < root.misc.criticalUrg) return
        addPopup(entry)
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
                popupModel.remove(popupModel.count - 1)
            }
        }
    }

    function dismissPopup(id) {
        const idx = findInModel(popupModel, "notifId", id)
        if (idx >= 0) popupModel.remove(idx)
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
        dismissPopup(id)
        let lrefs = root._liveRefs
        delete lrefs[id]
        root._liveRefs = lrefs
    }

    function clearHistory() {
        historyModel.clear()
        popupModel.clear()
        root._liveRefs = {}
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
                        console.log("invokeAction: OK id=" + notifId + " action=" + actionId)
                        invoked = true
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

    function getGroups() {
        let groups = []
        let keyMap = {}
        
        for (let i = 0; i < historyModel.count; i++) {
            const item = historyModel.get(i)
            if (!item) continue
            
            const key = item.appKey
            
            if (keyMap[key] === undefined) {
                keyMap[key] = groups.length
                groups.push({ 
                    appKey: key, 
                    app: item.app, 
                    appName: item.app,
                    indices: [i] 
                })
            } else {
                groups[keyMap[key]].indices.push(i)
            }
        }
        
        return groups
    }

    function isGroupExpanded(appKey) {
        return root._groupExpanded[appKey] || false
    }

    function toggleGroup(appKey) {
        let ne = Object.assign({}, root._groupExpanded)
        ne[appKey] = !ne[appKey]
        root._groupExpanded = ne
    }

    function appIconGlyph(appName) {
        const c = (appName || "").toLowerCase()
        for (let i = 0; i < root.iconMap.length; i++) {
            let keys = root.iconMap[i].keys
            for (let j = 0; j < keys.length; j++) {
                if (c.includes(keys[j])) return root.iconMap[i].icon
            }
        }
        return root.misc.fallbackIcon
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
