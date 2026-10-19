pragma Singleton
import QtQuick
import Quickshell

// FocusMode — distraction-free toggle: hides the bar (shell.qml) and drops gaps,
// borders, rounding and inactive opacity; the previous values are saved and restored.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property string cacheFile: Quickshell.env("HOME") + "/.cache/quickshell/focus-mode.json"

    readonly property var focusValues: ({
        gaps_in:          0,
        gaps_out:         0,
        border_size:      0,
        rounding:         0,
        inactive_opacity: 1.0
    })

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool active: false

    // ── HELPERS ───────────────────────────────────────────────────────────────
    function runCmd(cmd) {
        Quickshell.execDetached(["bash", "-c", cmd])
    }

    function _cmdOn() {
        const T = HyprConfig.themeLua, C = root.cacheFile, v = root.focusValues
        return HyprConfig.getn
            + "mkdir -p \"$(dirname '" + C + "')\"\n"
            + "gin=$(getn general gaps_in '" + T + "')\n"
            + "gout=$(getn general gaps_out '" + T + "')\n"
            + "bsz=$(getn general border_size '" + T + "')\n"
            + "round=$(getn decoration rounding '" + T + "')\n"
            + "iop=$(getn decoration inactive_opacity '" + T + "')\n"
            + "printf '{\"gaps_in\":%s,\"gaps_out\":%s,\"border_size\":%s,\"rounding\":%s,\"inactive_opacity\":%s}' "
            + "\"${gin:-5}\" \"${gout:-10}\" \"${bsz:-1}\" \"${round:-10}\" \"${iop:-0.9}\" > '" + C + "'\n"
            + "hyprctl eval \"hl.config({ general = { gaps_in = " + v.gaps_in + ", gaps_out = " + v.gaps_out + ", border_size = " + v.border_size + " }, "
            + "decoration = { rounding = " + v.rounding + ", inactive_opacity = " + v.inactive_opacity + " } })\"\n"
    }

    function _cmdOff() {
        const C = root.cacheFile
        return "if [ -f '" + C + "' ]; then\n"
            + "  gin=$(jq -r .gaps_in '" + C + "'); gout=$(jq -r .gaps_out '" + C + "')\n"
            + "  bsz=$(jq -r .border_size '" + C + "')\n"
            + "  round=$(jq -r .rounding '" + C + "'); iop=$(jq -r .inactive_opacity '" + C + "')\n"
            + "  hyprctl eval \"hl.config({ general = { gaps_in = $gin, gaps_out = $gout, border_size = $bsz }, "
            + "decoration = { rounding = $round, inactive_opacity = $iop } })\"\n"
            + "  rm -f '" + C + "'\n"
            + "fi\n"
    }

    // ── PUBLIC API ────────────────────────────────────────────────────────────
    function toggle() {
        root.active = !root.active
        root.runCmd(root.active ? root._cmdOn() : root._cmdOff())
    }
}
