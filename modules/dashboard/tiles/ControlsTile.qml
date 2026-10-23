import QtQuick
import QtQuick.Layouts
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../components/devices" as Devices

// ControlsTile — the Dashboard's row of toggles: Wi-Fi, Bluetooth, power profile
// and Settings. With one accessory the Bluetooth button rings its battery
// (DeviceBattery), with more it shows the count; a right click unfolds the
// per-device list below. A right click on the power profile opens Performance.

ColumnLayout {
    id: root

    property bool active: true

    signal settingsRequested()
    signal performanceRequested()
    signal closeRequested()

    spacing: Theme.gapCard

    // ── WI-FI / BLUETOOTH ─────────────────────────────────────────────────────
    readonly property int strLenMax: 12
    function cut(str) { return str.length > root.strLenMax ? str.slice(0, root.strLenMax) : str }

    readonly property bool   wifiOn:    Svc.Network.wifiEnabled
    readonly property string wifiLabel: Svc.Network.active ? root.cut(Svc.Network.active.name) : "Wi-Fi"

    readonly property bool   btOn:     Svc.BluetoothService.enabled
    readonly property var    btDevice: Svc.BluetoothService.connected[0] ?? null
    readonly property string btLabel:  root.btDevice ? root.cut(root.btDevice.name) : (root.btOn ? "On" : "Off")

    // ── ACCESSORY BATTERY ─────────────────────────────────────────────────────
    property bool showDevices: false
    readonly property int deviceCount:  Svc.DeviceBattery.devices.length
    readonly property var lowestDevice: root.deviceCount === 1 ? Svc.DeviceBattery.lowest : null

    // DeviceBattery reads (buds channel, KDE Connect) only while the Dashboard is open
    Binding {
        target:   Svc.DeviceBattery
        property: "running"
        value:    root.active
    }

    // ── POWER PROFILE ─────────────────────────────────────────────────────────
    // Look of each profile (the cycle itself lives in PowerProfileService)
    readonly property var perfMap: ({
        "balanced":    { icon: "󰾅", label: "Auto",      color: Theme.accent    },
        "performance": { icon: "󰓅", label: "Max",       color: Theme.accentRed },
        "power-saver": { icon: "󰾆", label: "Powersave", color: Theme.fgMain    }
    })
    readonly property var perf: root.perfMap[Svc.PowerProfileService.profile]
                                ?? { icon: "󰓅", label: "Auto", color: Theme.accent }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.gapCard

        Lib.ExpressiveButton {
            icon:      root.wifiOn ? "󰖩" : "󰖪" // wifi_connected / wifi_off
            label:     root.wifiLabel
            active:    root.wifiOn
            onClicked: Svc.Network.toggleWifi()
        }
        Lib.ExpressiveButton {
            icon:      root.lowestDevice ? root.lowestDevice.icon
                     : !root.btOn ? "󰂲" : (root.btDevice ? "󰂱" : "󰂯") // bt_off / bt_connected / bt_on
            label:     root.lowestDevice ? Math.round(root.lowestDevice.level * 100) + "%"
                     : root.deviceCount > 1 ? root.deviceCount + " devices" : root.btLabel
            active:    root.btOn
            progress:  root.lowestDevice ? root.lowestDevice.level : -1
            onClicked:      Svc.BluetoothService.toggle()
            onRightClicked: root.showDevices = !root.showDevices
        }
        Lib.ExpressiveButton {
            icon:            root.perf.icon
            label:           root.perf.label
            active:          Svc.PowerProfileService.profile === "performance"
            customIconColor: root.perf.color
            hasCustomColor:  true
            onClicked:       Svc.PowerProfileService.cycle()
            onRightClicked:  root.performanceRequested()
        }
        Lib.ExpressiveButton {
            icon:            "󰒓" // settings gear
            label:           "Settings"
            active:          true
            customIconColor: Theme.accent
            hasCustomColor:  true
            onClicked: {
                root.closeRequested()
                root.settingsRequested()
            }
        }
    }

    Devices.DeviceBatteryList {
        Layout.fillWidth:       true
        Layout.preferredHeight: implicitHeight
        expanded:               root.showDevices
        onCloseRequested:       root.closeRequested()
    }
}
