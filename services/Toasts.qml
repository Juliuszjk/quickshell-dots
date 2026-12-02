pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Toasts — short state-change messages under the OSD: Caps / Num Lock, the
// charger, the power profile, Bluetooth audio devices, Game Mode, Night Light,
// Tailscale, USB drives, battery care, Fn lock, the touchpad, airplane mode,
// the microphone and the headset's music / call mode. They aren't notifications: no history, and a new
// one replaces the shown one. The OSD window draws `current` (null while nothing is shown).
// Caps / Num Lock come from Hyprland binds (`quickshell:lockKeys`, see shell.qml),
// USB drives from one long-running `udevadm monitor`.

Singleton {
    id: root

    readonly property int duration:     1800
    readonly property int durationKeys: 1200

    property var current: null   // { icon, title, detail, on, serial }
    property int serial:  0

    function show(icon, title, detail, on, ms) {
        root.current = { icon: icon, title: title, detail: detail || "", on: on !== false, serial: ++root.serial }
        hideTimer.interval = ms || root.duration
        if (!root.hovered) hideTimer.restart()
    }

    Timer {
        id: hideTimer
        onTriggered: root.current = null
    }

    // The pointer over the shown toast keeps it up; it goes the full time after the pointer leaves
    property bool hovered: false
    onHoveredChanged: if (current) { if (hovered) hideTimer.stop(); else hideTimer.restart() }

    // Native services report their state once after startup; that isn't a change
    property bool armed: false
    Timer { interval: 3000; running: true; onTriggered: root.armed = true }

    // ── CHARGER ───────────────────────────────────────────────────────────────
    readonly property bool plugged: Battery.plugged
    onPluggedChanged: if (armed)
        show(plugged ? "󰚥" : "󰚦", plugged ? "Charging" : "On battery", Battery.percent + "%", plugged)

    // ── POWER PROFILE ─────────────────────────────────────────────────────────
    readonly property string profile: PowerProfileService.profile
    readonly property var profiles: ({
        "performance": { icon: "󰓅",  name: "Performance" },
        "balanced":    { icon: "󰾅",   name: "Balanced" },
        "power-saver": { icon: "󰌪", name: "Power saver" }
    })
    onProfileChanged: {
        const p = profiles[profile]
        if (armed && p) show(p.icon, "Power profile", p.name, true)
    }

    // ── MODES ─────────────────────────────────────────────────────────────────
    readonly property bool gameMode: GameMode.active
    onGameModeChanged: if (armed)
        show("󰊗", "Game Mode", gameMode ? "On" : "Off", gameMode)

    readonly property var nightIcons: ["󰖨", "󰆉", "󰖔"]
    readonly property int nightMode: NightLight.mode
    onNightModeChanged: if (armed)
        show(nightIcons[nightMode] ?? nightIcons[0], "Night Light",
             NightLight.modes[nightMode]?.label ?? "", nightMode > 0)

    // ── BLUETOOTH AUDIO ───────────────────────────────────────────────────────
    // The battery level often arrives a moment after the connection; while the
    // device's toast is still up it's updated in place
    readonly property int durationBt: 3000
    readonly property var btAudio: BluetoothService.connected
        .filter(d => String(d.icon || "").startsWith("audio"))
        .map(d => ({ address: d.address, name: d.name || d.deviceName || "Bluetooth device",
                     battery: d.batteryAvailable ? Math.round(d.battery * 100) : -1 }))
    property var    _btKnown: ({})
    property string _btShown: ""   // address whose "Connected" toast is up

    function btDetail(d) { return "Connected" + (d.battery >= 0 ? " · " + d.battery + "%" : "") }

    onBtAudioChanged: {
        const now = {}
        for (const d of btAudio) now[d.address] = d
        if (armed) {
            for (const a in now) {
                const d = now[a], was = _btKnown[a]
                if (!was) {
                    show("󰋋", d.name, btDetail(d), true, durationBt)
                    _btShown = a
                } else if (was.battery !== d.battery && _btShown === a && current && current.title === d.name) {
                    show("󰋋", d.name, btDetail(d), true, durationBt)
                }
            }
            for (const a in _btKnown) if (!(a in now)) {
                show("󰋋", _btKnown[a].name, "Disconnected", false, durationBt)
                _btShown = ""
            }
        }
        _btKnown = now
    }

    // ── TAILSCALE ─────────────────────────────────────────────────────────────
    readonly property bool tailnet: Tailscale.running
    onTailnetChanged: if (armed && Tailscale.available)
        show(Tailscale.icon, "Tailscale", tailnet ? "Connected" : "Disconnected", tailnet)

    // ── LAPTOP (battery care, Fn lock, touchpad) ──────────────────────────────
    readonly property bool care: Laptop.batteryCare
    onCareChanged: if (armed && Laptop.hasAcpi)
        show("󱈏", "Battery care", care ? "Charging stops at ~80%" : "Charges to 100%", care)
    readonly property bool fnLock: Laptop.fnLock
    onFnLockChanged: if (armed && Laptop.hasAcpi)
        show("󰌌", "Fn lock", fnLock ? "On" : "Off", fnLock, durationKeys)
    readonly property bool touchpad: Laptop.touchpad
    onTouchpadChanged: if (armed)
        show("󰝁", "Touchpad", touchpad ? "On" : "Off", touchpad)

    // ── AIRPLANE MODE ─────────────────────────────────────────────────────────
    // rfkill's event stream: the first lines are the current state, then changes;
    // airplane = every Wi-Fi radio soft-blocked (what the AirplaneMode key does)
    property var _wlan: ({})
    property bool _airplane: false
    Process {
        id: rfkill
        command: ["setpriv", "--pdeathsig", "TERM", "--", "rfkill", "event"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/idx (\d+) type (\d+) op (\d+) soft (\d+)/)
                if (!m || m[2] !== "1") return
                const w = root._wlan
                if (m[3] === "1") delete w[m[1]]; else w[m[1]] = m[4] === "1"
                root._wlan = w
                const ids = Object.keys(w)
                const air = ids.length > 0 && ids.every(k => w[k])
                if (air !== root._airplane) {
                    root._airplane = air
                    if (root.armed) root.show(air ? "󰀝" : "󰀞", "Airplane mode", air ? "On" : "Off", air)
                }
            }
        }
        onExited: rfkillRestart.start()
    }
    Timer { id: rfkillRestart; interval: 5000; onTriggered: rfkill.running = true }

    // ── MICROPHONE ────────────────────────────────────────────────────────────
    // Muting (key, Tools, Settings) and the mic keys' volume steps
    readonly property bool micMuted: Audio.micMuted
    function micToast() {
        show(micMuted ? "󰍭" : "󰍬", "Microphone", micMuted ? "Muted" : Audio.volumeOf(Audio.source) + "%",
             !micMuted, durationKeys)
    }
    onMicMutedChanged: if (armed) micToast()
    Connections {
        target: Audio
        function onMicStepped() { if (root.armed) root.micToast() }
    }

    // ── HEADSET MODE ──────────────────────────────────────────────────────────
    // A Bluetooth sink's profile: A2DP for music, HFP/HSP for calls with its mic
    readonly property string headsetProfile: {
        const n = Audio.sink
        return n && String(n.name).startsWith("bluez_") ? (n.properties["api.bluez5.profile"] ?? "") : ""
    }
    // Switching drops the headset's sink for a moment, so the profile is compared
    // with the last one seen, not with that empty gap
    property string _lastProfile: ""
    onHeadsetProfileChanged: {
        const p = headsetProfile, was = _lastProfile
        if (p === "") return
        _lastProfile = p
        if (!armed || was === "" || p.startsWith("a2dp") === was.startsWith("a2dp")) return
        const codec = String(Audio.sink.properties["api.bluez5.codec"] ?? "").toUpperCase()
        if (p.startsWith("a2dp")) show("󰋋", "Music mode", codec ? "High fidelity · " + codec : "High fidelity", true, durationBt)
        else                      show("󰋋", "Call mode", "Headset microphone on", true, durationBt)
    }

    // ── CAPS / NUM LOCK ───────────────────────────────────────────────────────
    // A non-consuming Hyprland bind on each key calls checkLockKeys(). Hyprland
    // updates the LED state a little after the press, so the main keyboard is
    // read every 40 ms until it differs from the last known state (up to 8 tries)
    property var _locks: null
    readonly property bool capsLock: _locks ? _locks.caps : false   // also for the lock screen
    readonly property bool numLock:  _locks ? _locks.num  : true
    property int _tries: 0
    function checkLockKeys() {
        root._tries = 8
        if (!devices.running) lockRetry.restart()
    }

    Timer {
        id: lockRetry
        interval: 40
        onTriggered: devices.running = true
    }

    Process {
        id: devices
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let kb = null
                try { kb = JSON.parse(text).keyboards.find(k => k.main) } catch (e) {}
                if (!kb) return
                const prev = root._locks
                root._locks = { caps: kb.capsLock, num: kb.numLock }
                if (prev && prev.caps !== kb.capsLock)
                    root.show("󰌎", "Caps Lock", kb.capsLock ? "On" : "Off", kb.capsLock, root.durationKeys)
                else if (prev && prev.num !== kb.numLock)
                    root.show("󰎤", "Num Lock", kb.numLock ? "On" : "Off", kb.numLock, root.durationKeys)
                else if (--root._tries > 0) { lockRetry.restart(); return }
                root._tries = 0
            }
        }
    }
    Component.onCompleted: devices.running = true

    // ── USB DRIVES ────────────────────────────────────────────────────────────
    // udev events, one property block per device, blocks split by empty lines.
    // pdeathsig: the monitor ends with the shell instead of lingering until its
    // next write
    property var _event: ({})

    Process {
        id: udev
        command: ["setpriv", "--pdeathsig", "TERM", "--",
                  "udevadm", "monitor", "--udev", "--subsystem-match=block", "--property"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.trim() !== "") {
                    const i = line.indexOf("=")
                    if (i > 0) root._event[line.slice(0, i)] = line.slice(i + 1)
                    return
                }
                const e = root._event
                root._event = {}
                if (e.ID_BUS !== "usb" || !(e.ACTION === "add" || e.ACTION === "remove")) return
                if (e.DEVTYPE !== "partition" && !(e.DEVTYPE === "disk" && e.ID_FS_TYPE)) return
                const name = e.ID_FS_LABEL || (e.ID_MODEL || "USB drive").replace(/_/g, " ")
                root.show("󱊞", name, e.ACTION === "add" ? "Connected" : "Removed", e.ACTION === "add")
            }
        }
        onExited: udevRestart.start()
    }
    Timer {
        id: udevRestart
        interval: 5000
        onTriggered: udev.running = true
    }
}
