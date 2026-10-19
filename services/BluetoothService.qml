pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

// BluetoothService — the default BlueZ adapter and its devices, through native
// Quickshell.Bluetooth. Turning the adapter on also lifts an rfkill soft block,
// otherwise BlueZ refuses to power it up.

Singleton {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool enabled:     adapter?.enabled ?? false
    readonly property bool discovering: adapter?.discovering ?? false

    readonly property var devices:   [...Bluetooth.devices.values]
    readonly property var connected: devices.filter(d => d.connected)
    readonly property bool anyConnected: connected.length > 0

    function setEnabled(on) {
        if (!root.adapter) return
        if (on) Quickshell.execDetached(["rfkill", "unblock", "bluetooth"])
        root.adapter.enabled = on
    }

    function toggle()          { setEnabled(!root.enabled) }
    function toggleDiscovery() { if (root.adapter) root.adapter.discovering = !root.adapter.discovering }

    // ── ICONS ─────────────────────────────────────────────────────────────────
    // Glyph for a device's BlueZ icon name (bar menu, Settings)
    function typeIcon(icon) {
        const i = (icon || "").toLowerCase()
        if (i.includes("headset") || i.includes("headphone")) return "󰋋"
        if (i.includes("speaker") || i.includes("audio")) return "󰓃"
        if (i.includes("phone")) return "󰄜"
        if (i.includes("mouse")) return "󰍽"
        if (i.includes("keyboard")) return "󰌌"
        if (i.includes("laptop") || i.includes("computer")) return "󰟀"
        if (i.includes("watch")) return "󰖉"
        if (i.includes("display") || i.includes("tv") || i.includes("video")) return "󰍹"
        if (i.includes("camera")) return "󰄀"
        return "󰂯"
    }

    // Glyph for a battery level 0–1
    function batteryIcon(level) {
        if (level >= 0.7)  return "󰂀"
        if (level >= 0.4)  return "󰁾"
        if (level >= 0.15) return "󰁻"
        return "󰂃"
    }
}
