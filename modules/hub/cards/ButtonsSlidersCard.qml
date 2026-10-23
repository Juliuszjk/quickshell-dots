import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../components/devices" as Devices

// ButtonsSlidersCard — Hub card with three sections:
//   1. Top row:    Wi-Fi / Bluetooth / CPU governor toggles (ExpressiveButton)
//   2. Middle row: Quick action pills (share / game mode / OCR / colour picker)
//   3. Bottom:     Brightness and volume sliders (ExpressiveSlider)
// Wi-Fi, Bluetooth, volume, brightness and the power profile come from the shared
// services (Network, BluetoothService, Audio, Brightness, PowerProfileService, GameMode).
// With one accessory the Bluetooth button rings its battery (DeviceBattery); a
// right click unfolds the per-device list under the first row.

Lib.Card {
    id: root

    signal closeRequested()
    signal batteryToggleRequested()
    signal settingsRequested()

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    property bool active:   true
    property bool autoMode: true


    // Quick actions — helper scripts from the repo's scripts/
    readonly property string scriptDir: Quickshell.shellDir + "/scripts/"
    readonly property var cmds: ({
        actShare:  [root.scriptDir + "share-to-phone"],
        actOcr:    [root.scriptDir + "ocr-grab"],
        actPicker: [root.scriptDir + "picker"]
    })

    readonly property var limits: ({
        strLenMax: 9,                    // max characters shown for SSID / BT device name
        volMax:    Svc.Audio.maxVolume   // volume slider maximum (allows boosting above 100%)
    })

    // Brightness icon thresholds — first match (descending) wins
    readonly property var sliderIcons: ({
        brightness: [
            { threshold: 75, icon: "󰃠" }, // bnessmax
            { threshold: 40, icon: "󰃟" }, // bness_40to75
            { threshold: 0,  icon: "󰃞" }  // bness_less40
        ],
        volume: [
            { threshold: 51, icon: "󰕾" }, // vol_50p
            { threshold: 1,  icon: "󰖀" }, // vol_50m
            { threshold: 0,  icon: "󰝟" }  // mute
        ]
    })

    // Look of each power profile (the cycle itself lives in PowerProfileService)
    readonly property var perfMap: ({
        "balanced":    { icon: "󰾅", label: "Auto",      color: Theme.accent    },
        "performance": { icon: "󰓅", label: "Max",       color: Theme.accentRed },
        "power-saver": { icon: "󰾆", label: "Powersave", color: Theme.fgMain    }
    })
    readonly property var perfFallback: ({ icon: "󰓅", label: "Auto", color: Theme.accent })

    // ── HELPERS ───────────────────────────────────────────────────────────────
    function cut(str) { return str.length > root.limits.strLenMax ? str.slice(0, root.limits.strLenMax) : str }

    function getBriIcon(val) { return root.sliderIcons.brightness.find(i => val >= i.threshold)?.icon ?? "󰃠" }
    function getVolIcon(val) {
        if (Svc.Audio.muted) return "󰝟"
        return root.sliderIcons.volume.find(i => val >= i.threshold)?.icon ?? "󰕾"
    }

    // ── WI-FI / BLUETOOTH ─────────────────────────────────────────────────────
    readonly property bool   wifiOn:    Svc.Network.wifiEnabled
    readonly property string wifiLabel: Svc.Network.active ? root.cut(Svc.Network.active.name) : "WiFi"

    readonly property bool   btOn:      Svc.BluetoothService.enabled
    readonly property var    btDevice:  Svc.BluetoothService.connected[0] ?? null
    readonly property string btLabel:   root.btDevice ? root.cut(root.btDevice.name) : (root.btOn ? "On" : "Off")

    // ── ACCESSORY BATTERY ─────────────────────────────────────────────────────
    property bool showDevices: false
    // Ring + percentage only for a single accessory; with more, the list tells them apart
    readonly property int deviceCount:  Svc.DeviceBattery.devices.length
    readonly property var lowestDevice: root.deviceCount === 1 ? Svc.DeviceBattery.lowest : null

    // DeviceBattery reads (buds channel, KDE Connect) only while the Hub is open
    Binding {
        target:   Svc.DeviceBattery
        property: "running"
        value:    root.active
    }

    // ── POWER PROFILE ─────────────────────────────────────────────────────────
    readonly property string cpuGov: Svc.PowerProfileService.profile

    function getPerfState() { return root.perfMap[root.cpuGov] || root.perfFallback }
    function togglePerf()   { Svc.PowerProfileService.cycle() }

    // ── QUICK ACTION BUTTON ───────────────────────────────────────────────────
    // Inline component for the icon-only action pills in the middle row.
    component QuickBtn: Rectangle {
        property string iconText:    ""
        property bool   isActive:    false
        property color  activeColor: Theme.accent
        signal tapped()

        Layout.fillWidth:       true
        Layout.preferredHeight: 46
        radius: 12
        color:  isActive ? activeColor : (hover.hovered ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06))
        scale:  tap.pressed ? 0.92 : 1.0

        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation  { duration: 150 } }

        Text {
            anchors.centerIn: parent
            text:           iconText
            font.family:    Theme.iconFont
            font.pixelSize: 20
            color:          isActive ? Theme.fgOnAccent : Theme.fgMain
        }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler   { id: tap;   onTapped: parent.tapped() }
    }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        spacing: 12
        width:   parent.width

        // Row 1 — main system toggles
        RowLayout {
            spacing:          12
            Layout.fillWidth: true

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
                icon:            root.getPerfState().icon
                label:           root.getPerfState().label
                active:          root.cpuGov === "performance"
                customIconColor: root.getPerfState().color
                hasCustomColor:  true
                onClicked:       root.togglePerf()
                onRightClicked:  root.batteryToggleRequested()
            }
            Lib.ExpressiveButton {
                icon:            "󰒓" // Settings gear icon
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

        // Accessory battery list, unfolded from the Bluetooth button
        Devices.DeviceBatteryList {
            Layout.fillWidth:       true
            Layout.preferredHeight: implicitHeight
            expanded:               root.showDevices
        }

        // Row 2 — quick action pills
        RowLayout {
            spacing:          12
            Layout.fillWidth: true

            QuickBtn { iconText: "";  onTapped: { root.closeRequested(); Quickshell.execDetached(root.cmds.actShare)  } }
            QuickBtn { iconText: "";  isActive: Svc.GameMode.active; onTapped: Svc.GameMode.toggle() }
            QuickBtn { iconText: "󰍹"; onTapped: { root.closeRequested(); Quickshell.execDetached(root.cmds.actOcr)   } }
            QuickBtn { iconText: "";  onTapped: { root.closeRequested(); Quickshell.execDetached(root.cmds.actPicker) } }
        }

        // Row 3 — brightness + volume sliders
        ColumnLayout {
            spacing:          8
            Layout.fillWidth: true

            Lib.ExpressiveSlider {
                id:          briS
                icon:        root.getBriIcon(value)
                from: 0; to: 100; value: Svc.Brightness.percent
                Layout.fillWidth: true
                accentColor:      Theme.accent
                onMoved: v => Svc.Brightness.set(v)
            }

            Lib.ExpressiveSlider {
                id:          volS
                icon:        root.getVolIcon(value)
                from: 0; to: root.limits.volMax; value: Svc.Audio.volume
                Layout.fillWidth: true
                accentColor:      Theme.accent
                onMoved: v => Svc.Audio.setVolume(Svc.Audio.sink, Math.round(v))
            }
        }
    }
}
