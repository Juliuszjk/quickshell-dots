import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

Item {
    id: root
    property var shell: null

    // Native Adapter Reference
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property string adapterName: adapter ? adapter.name : "Unknown Adapter"
    readonly property bool isDiscovering: adapter ? adapter.discovering : false
    readonly property bool powerOn: adapter ? adapter.enabled : false

    // Real-time monitored device list from Quickshell
    readonly property var _allDevices: Bluetooth.devices ? [...Bluetooth.devices.values] : []

    // Maintain raw object references to preserve reactive property notifications
    readonly property var pairedDevices: _allDevices.filter(d => d.paired || d.bonded)
    readonly property var availableDevices: _allDevices.filter(d => !(d.paired || d.bonded))

    // Asynchronous backend process executor
    Process {
        id: cmdProcess
        onExited: function(exitCode) {
            console.log("[BluetoothRoot] Process command executed with code: " + exitCode)
        }
    }

    function runCmd(cmdArray) {
        cmdProcess.running = false
        cmdProcess.command = cmdArray
        cmdProcess.running = true
    }

    function refreshStatus() {
        console.log("[BluetoothRoot] Native BlueZ reactive sync established.")
    }

    function togglePower() {
        if (adapter) adapter.enabled = !adapter.enabled
    }

    function toggleDiscovery() {
        if (adapter) adapter.discovering = !adapter.discovering
    }

    function renameAdapter(newName) {
        if (newName.trim() !== "") {
            runCmd(["bluetoothctl", "system-alias", newName.trim()])
        }
    }

    function toggleDeviceConnection(dev) {
        if (!dev) return
        if (dev.connected) dev.disconnect()
        else dev.connect()
    }

    function renameDevice(dev, newName) {
        if (dev && newName.trim() !== "") {
            runCmd(["bluetoothctl", "alias", dev.address, newName.trim()])
        }
    }

    function toggleTrust(dev) {
        if (dev) dev.trusted = !dev.trusted
    }

    function toggleBlock(dev) {
        if (dev) dev.blocked = !dev.blocked
    }

    function forgetDevice(dev) {
        if (dev) dev.forget()
    }

    function deviceTypeIcon(icon) {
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
}
