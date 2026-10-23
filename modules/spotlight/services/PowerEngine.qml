import QtQuick

// PowerEngine — power/session actions for Spotlight. `action` is a PowerActions
// id; Content runs it through the shared PowerActions service. Same list, labels
// and icons as the Dashboard power menu (PowerMenuGrid.qml); keep the two in sync.
Item {
    id: root

    // ── CONFIG ────────────────────────────────────────────────────────────────
    readonly property var commands: [
        { name: "Lock",      iconText: "", action: "lock" },
        { name: "Suspend",   iconText: "", action: "suspend" },
        { name: "Logout",    iconText: "", action: "logout" },
        { name: "Hibernate", iconText: "󰤄", action: "hibernate" },
        { name: "Reboot",    iconText: "", action: "reboot" },
        { name: "Shutdown",  iconText: "", action: "shutdown" }
    ]

    // ── SEARCH ────────────────────────────────────────────────────────────────
    // isExplicit = true:  dedicated /p mode — show all on empty query
    // isExplicit = false: global mode — require 2+ chars to reduce noise
    function search(query, limit, isExplicit = false) {
        const q = query.trim().toLowerCase()
        if (!isExplicit && q.length < 2) return []
        return root.commands
            .filter(cmd => (isExplicit && q === "") || cmd.name.toLowerCase().startsWith(q))
            .slice(0, limit)
            .map(cmd => ({ name: cmd.name, iconText: cmd.iconText, action: cmd.action, type: "power" }))
    }
}
