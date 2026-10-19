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
}
