import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../../utils" as Lib

// WindowEngine — open windows from native Hyprland.toplevels (kept live by
// Quickshell's Hyprland IPC), searchable by title and class. Each result carries
// the app's theme icon (desktop entry looked up by class) and a Nerd Font fallback.

Item {
    id: root

    // ── STATE ─────────────────────────────────────────────────────────────────
    // Only real, mapped windows: apps like Spotify open short-lived helper toplevels
    // with no workspace and a bare app id as title, which would show up as duplicates
    readonly property var windows: Hyprland.toplevels.values.filter(t =>
        t.address && t.workspace && t.title && t.lastIpcObject?.mapped !== false)

    // Class from the last IPC snapshot, or the Wayland app id
    function classOf(t) { return t.lastIpcObject?.class || t.wayland?.appId || "" }

    // "1" for a normal workspace, "special: magic" for a scratchpad
    function workspaceLabel(ws) {
        const name = ws?.name ?? ""
        return name.startsWith("special:") ? "special: " + name.slice(8) : name
    }

    // Fills lastIpcObject (class) for windows opened since the last refresh
    function refresh() { Hyprland.refreshToplevels() }

    // ── SEARCH ────────────────────────────────────────────────────────────────
    function search(query, limit) {
        const terms = query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0)

        return root.windows
            .filter(t => {
                if (terms.length === 0) return true
                const title = (t.title || "").toLowerCase()
                const cls   = root.classOf(t).toLowerCase()
                return terms.every(q => title.includes(q) || cls.includes(q))
            })
            .slice(0, limit)
            .map(t => ({
                name:      t.title || root.classOf(t) || "Unknown Window",
                icon:      DesktopEntries.heuristicLookup(root.classOf(t))?.icon ?? "",
                iconText:  Lib.Icons.forApp(root.classOf(t) + " " + t.title, "󰖯"),
                action:    "address:0x" + t.address,
                workspace: root.workspaceLabel(t.workspace),
                type:      "window"
            }))
    }
}
