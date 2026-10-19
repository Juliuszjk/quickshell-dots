pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// GameMode — max-performance Hyprland look: no animations, blur, shadows, gaps
// or rounding. Turning it off reloads the Hyprland config, which restores every
// value (and ends FocusMode, which is reset here too). Active = animations off,
// read from Hyprland, so the state also survives a shell restart.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property string onConfig: "hl.config({ "
        + "animations = { enabled = false }, "
        + "decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = false } }, "
        + "general = { gaps_in = 0, gaps_out = 0, border_size = 1 } })"
    readonly property string icon: Quickshell.shellDir + "/assets/icons/notifications/controller.png"

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool active: false

    Process {
        id: probe
        command: ["hyprctl", "-j", "getoption", "animations:enabled"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try   { root.active = JSON.parse(text).bool === false }
                catch (e) {}
            }
        }
    }

    function refresh() { if (!probe.running) probe.running = true }

    // ── PUBLIC API ────────────────────────────────────────────────────────────
    function toggle() {
        root.active = !root.active
        const tag = "string:x-canonical-private-synchronous:gamemode-notify"
        if (root.active) {
            Quickshell.execDetached(["bash", "-c",
                "hyprctl eval \"$1\" >/dev/null && notify-send -h \"$2\" -u low -i \"$3\" 'Game Mode' 'ON: Max Performance'",
                "game-mode", root.onConfig, tag, root.icon])
        } else {
            FocusMode.active = false
            Quickshell.execDetached(["bash", "-c",
                "hyprctl reload >/dev/null && notify-send -h \"$1\" -i \"$2\" 'Game Mode' 'OFF: Normal Mode'",
                "game-mode", tag, root.icon])
        }
    }
}
