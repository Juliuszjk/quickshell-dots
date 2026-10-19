import QtQuick

// PowerEngine — power/session actions for Spotlight. `action` is a PowerActions
// id; Content runs it through the shared PowerActions service.
Item {
    id: root

    // ── CONFIG ────────────────────────────────────────────────────────────────
    readonly property var commands: [
        { name: "Shutdown", iconText: "", action: "shutdown" },
        { name: "Reboot",   iconText: "", action: "reboot" },
        { name: "Sleep",    iconText: "⏾", action: "suspend" },
        { name: "Lock",     iconText: "", action: "lock" },
        { name: "Log Out",  iconText: "", action: "logout" }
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
