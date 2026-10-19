import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme

// ButtonsSlidersCard — Hub card with three sections:
//   1. Top row:    Wi-Fi / Bluetooth / CPU governor toggles (ExpressiveButton)
//   2. Middle row: Quick action pills (share / game mode / OCR / colour picker)
//   3. Bottom:     Brightness and volume sliders (ExpressiveSlider)
// Wi-Fi, Bluetooth, volume, brightness and the power profile come from the shared
// services (Network, BluetoothService, Audio, Brightness, UPower PowerProfiles).

Lib.Card {
    id: root

    signal closeRequested()
    signal batteryToggleRequested()
    signal settingsRequested()

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    property bool active:   true
    property bool autoMode: true


    // Shell commands — polling and one-shot actions
    readonly property var cmds: ({
        gamePoll:  "hyprctl getoption animations:enabled | grep -q 'int: 0' && echo true || echo false",
        actShare:  "share-to-phone",
        actGame:   "GameMode",
        actOcr:    "ocr-grab",
        actPicker: "picker"
    })

    readonly property var limits: ({
        strLenMax: 9,                    // max characters shown for SSID / BT device name
        gamePoll:  2000,                 // ms — game mode (animations disabled) check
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

    // CPU governor cycle: balanced → performance → power-saver → balanced
    readonly property var perfMap: ({
        "balanced":    { next: "performance", icon: "󰾅", label: "Auto",      color: Theme.accent    },
        "performance": { next: "power-saver", icon: "󰓅", label: "Max",       color: Theme.accentRed },
        "power-saver": { next: "balanced",    icon: "󰾆", label: "Powersave", color: Theme.fgMain    }
    })
    readonly property var perfFallback: ({ next: "balanced", icon: "󰓅", label: "Auto", color: Theme.accent })

    // ── HELPERS ───────────────────────────────────────────────────────────────
    function sh(cmd)  { return ["bash", "-lc", cmd] }
    function det(cmd) { Quickshell.execDetached(sh(cmd)) }

    function cut(str) { return str.length > root.limits.strLenMax ? str.slice(0, root.limits.strLenMax) : str }

    function cmdPerf(nextGov) {
        let cpuGov = (nextGov === "performance") ? "performance" : "powersave";
        let acpiGov = (nextGov === "power-saver") ? "low-power" : nextGov;
        return "powerprofilesctl set " + nextGov + " ; echo " + acpiGov + " | sudo tee /sys/firmware/acpi/platform_profile ; sudo cpupower frequency-set -g " + cpuGov;
    }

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

    // ── POWER PROFILE ─────────────────────────────────────────────────────────
    // Read natively; setting it also changes the ACPI profile and CPU governor (sudo).
    // power-profiles-daemon reports some switches (e.g. to power-saver) ~3 s late, so
    // the clicked profile is shown right away until the daemon catches up.
    readonly property string sysGov: PowerProfiles.profile === PowerProfile.Performance ? "performance"
                                   : PowerProfiles.profile === PowerProfile.PowerSaver  ? "power-saver"
                                   : "balanced"
    property string _pendingGov: ""
    readonly property string cpuGov: _pendingGov || sysGov

    onSysGovChanged: if (sysGov === _pendingGov) _pendingGov = ""
    Timer { id: perfPending; interval: 5000; onTriggered: root._pendingGov = "" }

    function getPerfState() { return root.perfMap[root.cpuGov] || root.perfFallback }
    function togglePerf() {
        root._pendingGov = root.getPerfState().next
        perfPending.restart()
        det(root.cmdPerf(root._pendingGov))
    }

    // ── GAME MODE ─────────────────────────────────────────────────────────────
    Svc.CommandPoll {
        id:       gamePoll
        running:  root.active && root.visible
        interval: root.limits.gamePoll
        command:  sh(root.cmds.gamePoll)
        parse:    function(o) { return String(o).trim() === "true" }
    }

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
                icon:      !root.btOn ? "󰂲" : (root.btDevice ? "󰂱" : "󰂯") // bt_off / bt_connected / bt_on
                label:     root.btLabel
                active:    root.btOn
                onClicked: Svc.BluetoothService.toggle()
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

        // Row 2 — quick action pills
        RowLayout {
            spacing:          12
            Layout.fillWidth: true

            QuickBtn { iconText: "";  onTapped: { root.closeRequested(); det(root.cmds.actShare)  } }
            QuickBtn { iconText: "";  isActive: gamePoll.value; onTapped: { gamePoll.value = !gamePoll.value; det(root.cmds.actGame) } }
            QuickBtn { iconText: "󰍹"; onTapped: { root.closeRequested(); det(root.cmds.actOcr)   } }
            QuickBtn { iconText: "";  onTapped: { root.closeRequested(); det(root.cmds.actPicker) } }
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
