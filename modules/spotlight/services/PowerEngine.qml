import QtQuick
import "../../../services" as Svc

// PowerEngine — power/session actions for Spotlight, from the shared PowerActions
// service. `action` is a PowerActions id, which Content runs through it.
Item {
    id: root

    // ── SEARCH ────────────────────────────────────────────────────────────────
    // isExplicit = true:  dedicated /p mode — show all on empty query
    // isExplicit = false: global mode — require 2+ chars to reduce noise
    function search(query, limit, isExplicit = false) {
        const q = query.trim().toLowerCase()
        if (!isExplicit && q.length < 2) return []
        return Svc.PowerActions.menu
            .filter(cmd => (isExplicit && q === "") || cmd.label.toLowerCase().startsWith(q))
            .slice(0, limit)
            .map(cmd => ({ name: cmd.label, iconText: cmd.icon, action: cmd.cmd, type: "power" }))
    }
}
