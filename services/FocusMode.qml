pragma Singleton
import QtQuick
import Quickshell

// FocusMode — distraction-free toggle: hides the bar (shell.qml) and drops gaps,
// borders, rounding and inactive opacity. The values are written to theme.lua
// through HyprOverrides, which restores the previous ones when it is turned off.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property var focusValues: ({
        "general:gaps_in":             0,
        "general:gaps_out":            0,
        "general:border_size":         0,
        "decoration:rounding":         0,
        "decoration:inactive_opacity": 1.0
    })

    // ── STATE ─────────────────────────────────────────────────────────────────
    readonly property bool active: HyprOverrides.isActive("focus")

    // ── PUBLIC API ────────────────────────────────────────────────────────────
    function toggle() {
        HyprOverrides.set("focus", root.active ? null : root.focusValues)
    }
}
