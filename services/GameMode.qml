pragma Singleton
import QtQuick
import Quickshell

// GameMode — max-performance Hyprland look: no animations, blur, shadows, gaps
// or rounding. The values are written to theme.lua through HyprOverrides, which
// restores the previous ones when it is turned off (FocusMode stays as it was).

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property var gameValues: ({
        "animations:enabled":        0,
        "decoration:rounding":       0,
        "decoration:shadow:enabled": 0,
        "decoration:blur:enabled":   0,
        "general:gaps_in":           0,
        "general:gaps_out":          0,
        "general:border_size":       1
    })
    readonly property string icon: Quickshell.shellDir + "/assets/icons/notifications/controller.png"

    // ── STATE ─────────────────────────────────────────────────────────────────
    readonly property bool active: HyprOverrides.isActive("game")

    // ── PUBLIC API ────────────────────────────────────────────────────────────
    function toggle() {
        const on = !root.active
        HyprOverrides.set("game", on ? root.gameValues : null)
        Quickshell.execDetached(["notify-send",
            "-h", "string:x-canonical-private-synchronous:gamemode-notify",
            "-u", "low", "-i", root.icon,
            "Game Mode", on ? "ON: Max Performance" : "OFF: Normal Mode"])
    }
}
