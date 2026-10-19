import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme

// ButtonsSlidersCard — Hub card with three sections:
//   1. Top row:    Wi-Fi / Bluetooth / CPU governor toggles (ExpressiveButton)
//   2. Middle row: Quick action pills (share / game mode / OCR / colour picker)
//   3. Bottom:     Brightness and volume sliders (ExpressiveSlider)
// Right-click on Wi-Fi / BT / sliders opens the corresponding menu overlay.

Lib.Card {
    id: root

    signal closeRequested()
    signal batteryToggleRequested()

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    property bool active:   true
    property bool autoMode: true

    readonly property string _qsRoot: Qt.resolvedUrl("../../").toString().replace("file://", "")

    // Shell commands — polling and one-shot actions
    readonly property var cmds: ({
        // Polling
        wifiOn:   "nmcli -t -f WIFI g 2>/dev/null | head -n1 || true",
        wifiSSID: "nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | awk -F: '$1==\"yes\"{print $2; exit}' || true",
        btOn:     "rfkill list bluetooth",
        btDev:    "pactl list cards 2>/dev/null | grep -A 20 'bluez_card' | grep 'device.description' | head -n1 | cut -d'=' -f2 | tr -d '\"'",
        volPoll:  "pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | grep -Po '\\d+(?=%)' | head -n1",
        briPoll:  "brightnessctl -m -d intel_backlight 2>/dev/null | cut -d, -f4 | tr -d '% ' || true",
        perfPoll: "powerprofilesctl get 2>/dev/null || echo 'balanced'",
        gamePoll: "hyprctl getoption animations:enabled | grep -q 'int: 0' && echo true || echo false",
        // Actions & menus
        actShare:  "share-to-phone",
        actGame:   "GameMode",
        actOcr:    "ocr-grab",
        actPicker: "picker"
    })

    readonly property var intervals: ({
        wifiOn:      2500,   // ms — Wi-Fi radio state check
        wifiSSID:    5000,   // ms — connected SSID check
        btOn:        3000,   // ms — Bluetooth rfkill state
        btDev:       3500,   // ms — connected BT device name
        volPoll:     1200,   // ms — sink volume check
        briPoll:     1500,   // ms — backlight brightness check
        perfPoll:    5000,   // ms — power profile check
        gamePoll:    2000,   // ms — game mode (animations disabled) check
        optLockout:  3500,   // ms — BT toggle lockout (prevents poll overwriting optimistic state)
        perfLockout: 3000    // ms — CPU governor lockout (same purpose)
    })

    readonly property var limits: ({
        strLenMax: 9,     // max characters shown for SSID / BT device name
        volMax:    150,   // volume slider maximum (allows boosting above 100%)
        briMax:    100    // brightness slider maximum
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

    function cmdWifi(on)      { return "nmcli radio wifi " + (on ? "on" : "off") }
    function cmdBt(unblock)   { return "rfkill " + (unblock ? "unblock" : "block") + " bluetooth" }
    function cmdVol(val)      { return "pactl set-sink-volume @DEFAULT_SINK@ " + val + "%" }
    function cmdBri(val)      { return "brightnessctl -d intel_backlight set " + val + "%" }
    function cmdPerf(nextGov) {
        let cpuGov = (nextGov === "performance") ? "performance" : "powersave";
        let acpiGov = (nextGov === "power-saver") ? "low-power" : nextGov;
        return "powerprofilesctl set " + nextGov + " ; echo " + acpiGov + " | sudo tee /sys/firmware/acpi/platform_profile ; sudo cpupower frequency-set -g " + cpuGov;
    }

    function getBriIcon(val) { return root.sliderIcons.brightness.find(i => val >= i.threshold)?.icon ?? "󰃠" }
    function getVolIcon(val) { return root.sliderIcons.volume.find(i => val >= i.threshold)?.icon ?? "󰕾" }

    // ── WI-FI ─────────────────────────────────────────────────────────────────
    Svc.CommandPoll {
        id:       wifiOn
        running:  root.active && root.visible
        interval: root.intervals.wifiOn
        command:  sh(root.cmds.wifiOn)
        parse:    function(o) { return String(o).trim() === "enabled" }
    }
    Svc.CommandPoll {
        id:       wifiSSID
        running:  root.active && root.visible
        interval: root.intervals.wifiSSID
        command:  sh(root.cmds.wifiSSID)
        parse: function(o) {
            const s = String(o).trim() || "WiFi"
            return s.length > root.limits.strLenMax ? s.slice(0, root.limits.strLenMax) : s
        }
    }
    function toggleWifi() { det(root.cmdWifi(!Boolean(wifiOn.value))) }

    // ── BLUETOOTH ─────────────────────────────────────────────────────────────
    // _optBt holds the optimistic state during the lockout window after a toggle.
    property bool _optBt:    false
    property bool _toggling: false
    Timer { id: optTimer; interval: root.intervals.optLockout; onTriggered: root._toggling = false }

    Svc.CommandPoll {
        id:       btOn
        running:  root.active && root.visible
        interval: root.intervals.btOn
        command:  sh(root.cmds.btOn)
        parse:    function(o) { return String(o).includes("Soft blocked: no") }
        onUpdated: if (!root._toggling) root._optBt = value
    }
    Svc.CommandPoll {
        id:       btDev
        running:  root.active && root.visible
        interval: root.intervals.btDev
        command:  sh(root.cmds.btDev)
        parse: function(o) {
            const d = String(o).trim()
            if (d.length > 0) return d.length > root.limits.strLenMax ? d.slice(0, root.limits.strLenMax) : d
            return btOn.value ? "On" : "Off"
        }
    }
    function toggleBt() {
        root._toggling = true
        root._optBt    = !btOn.value
        optTimer.restart()
        det(root.cmdBt(root._optBt))
    }

    // ── VOLUME ────────────────────────────────────────────────────────────────
    Svc.CommandPoll {
        id:       volPoll
        running:  root.active && root.visible
        interval: root.intervals.volPoll
        command:  sh(root.cmds.volPoll)
        parse:    function(o) { const n = parseInt(String(o).trim()); return isFinite(n) ? n : 0 }
        onUpdated: if (!volS.pressed) volS.value = value
    }

    // ── BRIGHTNESS ────────────────────────────────────────────────────────────
    Svc.CommandPoll {
        id:       briPoll
        running:  root.active && root.visible
        interval: root.intervals.briPoll
        command:  sh(root.cmds.briPoll)
        parse:    function(o) { const n = Number(String(o).trim()); return isFinite(n) ? n : 50 }
        onUpdated: if (!briS.pressed) briS.value = value
    }

    // ── CPU GOVERNOR ──────────────────────────────────────────────────────────
    // _isChanging locks out the poll briefly after a toggle so the UI doesn't
    // revert to the old value before the system applies the change.
    property string cpuGov:      "balanced"
    property bool   _isChanging: false
    Timer { id: pollLockout; interval: root.intervals.perfLockout; onTriggered: root._isChanging = false }

    Svc.CommandPoll {
        id:       perfPoll
        running:  root.active && root.visible && !root._isChanging
        interval: root.intervals.perfPoll
        command:  sh(root.cmds.perfPoll)
        parse:    function(o) { return String(o).trim() }
        onUpdated: root.cpuGov = value
    }

    function getPerfState() { return root.perfMap[root.cpuGov] || root.perfFallback }
    function togglePerf() {
        root._isChanging = true
        pollLockout.restart()
        const nextGov = root.getPerfState().next
        root.cpuGov   = nextGov
        det(root.cmdPerf(nextGov))
    }

    // ── GAME MODE ─────────────────────────────────────────────────────────────
    Svc.CommandPoll {
        id:       gamePoll
        running:  root.active && root.visible
        interval: root.intervals.gamePoll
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
                icon:   wifiOn.value ? "󰖩" : "󰖪" // wifi_connected / wifi_off
                label:  String(wifiSSID.value || "WiFi")
                active: Boolean(wifiOn.value)
                onClicked:      toggleWifi()
            }
            Lib.ExpressiveButton {
                icon:   !btOn.value ? "󰂲" : (String(btDev.value) !== "On" ? "󰂱" : "󰂯") // bt_off / bt_connected / bt_on
                label:  String(btDev.value || "Off")
                active: Boolean(btOn.value)
                onClicked:      toggleBt()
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
                    settingsWindow.toggle()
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
                from: 0; to: root.limits.briMax; value: 50
                Layout.fillWidth: true
                accentColor:      Theme.accent
                onUserChanged:    det(root.cmdBri(Math.round(value)))
                TapHandler {
                    acceptedButtons: Qt.RightButton
                }
            }

            Lib.ExpressiveSlider {
                id:          volS
                icon:        root.getVolIcon(value)
                from: 0; to: root.limits.volMax; value: 0
                Layout.fillWidth: true
                accentColor:      Theme.accent
                onUserChanged:    det(root.cmdVol(Math.round(value)))
                TapHandler {
                    acceptedButtons: Qt.RightButton
                }
            }
        }
    }
}
