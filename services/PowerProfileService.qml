pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// PowerProfileService — the power profile ("balanced" / "performance" /
// "power-saver"), read natively from power-profiles-daemon. Setting it also
// switches the ACPI platform profile and the CPU governor (sudo, NOPASSWD for
// tee and cpupower). The daemon reports some switches (e.g. to power-saver)
// ~3 s late, so the requested profile is shown right away until it catches up.
// On battery the system disables "performance", so cycle() skips it there.

Singleton {
    id: root

    // ── STATE ─────────────────────────────────────────────────────────────────
    readonly property string systemProfile: PowerProfiles.profile === PowerProfile.Performance ? "performance"
                                          : PowerProfiles.profile === PowerProfile.PowerSaver  ? "power-saver"
                                          : "balanced"
    property string _pending: ""
    readonly property string profile: root._pending || root.systemProfile

    readonly property var order: UPower.onBattery ? ["balanced", "power-saver"]
                                                  : ["balanced", "performance", "power-saver"]

    onSystemProfileChanged: if (root.systemProfile === root._pending) root._pending = ""
    Timer { id: pendingTimer; interval: 5000; onTriggered: root._pending = "" }

    // ── PUBLIC API ────────────────────────────────────────────────────────────
    function set(p) {
        root._pending = p
        pendingTimer.restart()
        const cpuGov  = p === "performance" ? "performance" : "powersave"
        const acpiGov = p === "power-saver" ? "low-power"   : p
        Quickshell.execDetached(["bash", "-c",
            "powerprofilesctl set \"$1\"; echo \"$2\" | sudo tee /sys/firmware/acpi/platform_profile >/dev/null; sudo cpupower frequency-set -g \"$3\" >/dev/null",
            "power-profile", p, acpiGov, cpuGov])
    }

    // balanced → performance → power-saver → balanced (on battery: balanced ↔ power-saver)
    function cycle() {
        const i = root.order.indexOf(root.profile)
        root.set(root.order[(i + 1) % root.order.length])
    }
}
