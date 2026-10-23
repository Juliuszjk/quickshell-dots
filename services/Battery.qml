pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Battery — single source of truth for the laptop battery, backed by native UPower.
// The bar pill and the Dashboard's health card bind to it. Charge cycles and the design
// capacity aren't exposed by UPower, so they're read from sysfs on refreshHealth().
// Sends a notification once when the charge drops below the low / critical level.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int batWarnLow:      20
    readonly property int batWarnCritical: 10

    readonly property var batIcons: ({
        charging: "󰂄",
        levels:   ["󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]
    })

    // ── DEVICE ────────────────────────────────────────────────────────────────
    readonly property UPowerDevice device:
        UPower.devices.values.find(d => d.nativePath === Hardware.battery) ?? UPower.displayDevice

    readonly property bool ready:       device?.ready ?? false
    readonly property int  percent:     ready ? Math.round(device.percentage * 100) : 0
    readonly property int  state:       device?.state ?? UPowerDeviceState.Unknown
    readonly property bool plugged:     !UPower.onBattery
    readonly property bool discharging: state === UPowerDeviceState.Discharging
    readonly property bool full:        state === UPowerDeviceState.FullyCharged
    // Plugged in counts as charging even when the charge limit holds it below 100%
    readonly property bool charging:    plugged || state === UPowerDeviceState.Charging

    readonly property string stateText: ready ? UPowerDeviceState.toString(state) : "Unknown"

    // "↓ 2h 15m" while discharging, "↑ 0h 40m" while charging
    readonly property string timeText: {
        if (full || (plugged && device.timeToFull <= 0)) return "Full"
        const secs = discharging ? device.timeToEmpty : device.timeToFull
        if (!(secs > 0)) return "--h --m"
        const mins = Math.floor(secs / 60)
        return (discharging ? "↓ " : "↑ ") + Math.floor(mins / 60) + "h " + (mins % 60) + "m"
    }

    // ── HEALTH ────────────────────────────────────────────────────────────────
    readonly property real healthPercent: device?.healthSupported ? device.healthPercentage : 0
    readonly property real energyFull:    device?.energyCapacity ?? 0                     // Wh
    readonly property real energyDesign:  (parseInt(designFile.text(), 10) || 0) / 1e6   // µWh → Wh
    readonly property int  cycles:        parseInt(cyclesFile.text(), 10) || 0

    readonly property string sysfsDir: "/sys/class/power_supply/" + Hardware.battery

    function refreshHealth() {
        cyclesFile.reload()
        designFile.reload()
    }

    FileView { id: cyclesFile; path: root.sysfsDir + "/cycle_count";        printErrors: false }
    FileView { id: designFile; path: root.sysfsDir + "/energy_full_design"; printErrors: false }

    function getBatIcon(cap, charging) {
        if (charging) return batIcons.charging
        const steps = [20, 30, 40, 50, 60, 70, 80, 90, 98]
        let i = 0
        while (i < steps.length && cap >= steps[i]) i++
        return batIcons.levels[i]
    }

    // ── LOW BATTERY WARNINGS ──────────────────────────────────────────────────
    property bool _warnedLow:      false
    property bool _warnedCritical: false

    function _checkLevel() {
        if (!root.ready) return
        if (!root.discharging) { _warnedLow = false; _warnedCritical = false; return }
        if (root.percent <= root.batWarnCritical && !_warnedCritical) {
            Quickshell.execDetached(["notify-send", "-u", "critical", "Battery Critically Low", "Please plug in your charger"])
            _warnedCritical = true; _warnedLow = true
        } else if (root.percent <= root.batWarnLow && !_warnedLow) {
            Quickshell.execDetached(["notify-send", "Battery Low", "Please plug in your charger"])
            _warnedLow = true
        }
    }

    onPercentChanged:     _checkLevel()
    onDischargingChanged: _checkLevel()
}
