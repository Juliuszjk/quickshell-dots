import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../../services" as Svc

// WindowEngine — open windows from native Hyprland.toplevels (kept live by
// Quickshell's Hyprland IPC), searchable by title and class. Icons are the same
// Nerd Font glyphs the bar's workspaces use (Svc.Hypr.getIcon).

Item {
    id: root

    // ── STATE ─────────────────────────────────────────────────────────────────
    // Only real, mapped windows: apps like Spotify open short-lived helper toplevels
    // with no workspace and a bare app id as title, which would show up as duplicates
    readonly property var windows: Hyprland.toplevels.values.filter(t =>
        t.address && t.workspace && t.title && t.lastIpcObject?.mapped !== false)

    // Changes only when a window opens, closes or gets its class, not on title changes
    readonly property string signature: root.windows.map(t => t.address + ":" + root.classOf(t)).join(" ")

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
                iconText:  Svc.Hypr.getIcon(root.classOf(t), t.title) || "󰖯",
                action:    "address:0x" + t.address,
                workspace: root.workspaceLabel(t.workspace),
                type:      "window"
            }))
    }

    // ── FOCUS ─────────────────────────────────────────────────────────────────
    // Command that focuses a result; it leaves an open scratchpad first, unless
    // the target window lives in one.
    function focusCommand(action, workspace) {
        const focusCmd = "hyprctl dispatch \"hl.dsp.focus({ window = '" + action + "' })\""
        const closeSpecialCmd =
            "[ -n \"$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .specialWorkspace.name')\" ] && " +
            "{ hyprctl dispatch \"hl.dsp.togglespecialworkspace('')\"; sleep 0.05; }; "
        return ["bash", "-c", workspace.startsWith("special:") ? focusCmd : closeSpecialCmd + focusCmd]
    }
}
