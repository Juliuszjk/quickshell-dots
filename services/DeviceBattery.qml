pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// DeviceBattery — battery of connected accessories in one list: Bluetooth devices
// through BlueZ, Galaxy Buds per earbud and case (scripts/buds-battery), and phones
// reachable over KDE Connect. Reads only while `running`; the Dashboard binds it to its
// visibility.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int phoneInterval: 60000

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool running: false

    // Each entry: { name, icon, phone, level (lowest part, 0–1), charging, parts: [{ label, level, charging }] }
    // A phone on Bluetooth reports its battery through BlueZ only in coarse steps
    // (97% shows as 100%), so a KDE Connect reading of the same phone replaces it
    readonly property var _bluetooth: BluetoothService.connected.map(d => root._fromBluetooth(d))
                                                                .filter(e => e !== null)
    readonly property var devices: [
        ...root._bluetooth.filter(b => !root._phones.some(p => p.name === b.name)),
        ...root._phones
    ]
    readonly property var lowest: devices.length > 0
        ? devices.reduce((a, b) => b.level < a.level ? b : a)
        : null

    // ── GALAXY BUDS ───────────────────────────────────────────────────────────
    // Matched on the device's own name; `name` is the user's alias (e.g. "Echo")
    readonly property var buds: BluetoothService.connected.find(d => /buds/i.test(d.deviceName)) ?? null
    property var _budsParts: null

    readonly property string _budsAddress: root.buds?.address ?? ""
    property bool _budsCooldown: false

    onBudsChanged: root._budsParts = null

    // The script exits when the channel drops or GalaxyBudsClient goes away;
    // a short cooldown then starts it again while the Dashboard is still open
    Process {
        running: root.running && root._budsAddress !== "" && !root._budsCooldown
        command: [Quickshell.shellDir + "/scripts/buds-battery", root._budsAddress]
        stdout: SplitParser {
            onRead: line => {
                try { root._budsParts = Object.assign({}, root._budsParts, JSON.parse(line)) }
                catch (e) { console.warn("DeviceBattery: bad buds-battery line:", line) }
            }
        }
        stderr: SplitParser { onRead: line => console.warn("DeviceBattery:", line) }
        onExited: if (root.running && root._budsAddress !== "") root._budsCooldown = true
    }

    Timer {
        interval:    5000
        running:     root._budsCooldown
        onTriggered: root._budsCooldown = false
    }

    // ── PHONES (KDE CONNECT) ──────────────────────────────────────────────────
    property var _phones: []

    CommandPoll {
        interval: root.phoneInterval
        running:  root.running
        command: ["sh", "-c",
            "kdeconnect-cli -a --id-name-only 2>/dev/null | while read -r id name; do " +
            "p=/modules/kdeconnect/devices/$id/battery; i=org.kde.kdeconnect.device.battery; " +
            "printf '%s\\t%s\\t%s\\n' \"$name\" " +
            "\"$(qdbus6 org.kde.kdeconnect $p $i.charge 2>/dev/null)\" " +
            "\"$(qdbus6 org.kde.kdeconnect $p $i.isCharging 2>/dev/null)\"; done"]
        parse: function(out) { return String(out ?? "").trim() }
        onUpdated: root._phones = String(value).split("\n").filter(l => l).map(l => {
            const [name, charge, charging] = l.split("\t")
            const level = parseInt(charge) / 100
            return isNaN(level) || level < 0 ? null : root._entry(name, "󰄜", true, [
                { label: "", level: level, charging: charging === "true" }
            ])
        }).filter(e => e !== null)
    }

    // ── ENTRIES ───────────────────────────────────────────────────────────────
    function _entry(name, icon, phone, parts) {
        const low = parts.reduce((a, b) => b.level < a.level ? b : a)
        return { name: name, icon: icon, phone: phone, level: low.level,
                 charging: parts.some(p => p.charging), parts: parts }
    }

    function _fromBluetooth(d) {
        const icon  = BluetoothService.typeIcon(d.icon)
        const phone = (d.icon || "").includes("phone")
        const b = d === root.buds ? root._budsParts : null
        if (b) {
            const parts = [
                { label: "L", level: b.left  / 100, charging: !!b.leftCharging },
                { label: "R", level: b.right / 100, charging: !!b.rightCharging }
            ]
            // 0 means the case hasn't reported (lid closed elsewhere, or out of range)
            if (b.case > 0) parts.push({ label: "Case", level: b.case / 100, charging: !!b.caseCharging })
            return root._entry(d.name, icon, phone, parts)
        }
        if (!d.batteryAvailable) return null
        return root._entry(d.name, icon, phone, [{ label: "", level: d.battery, charging: false }])
    }
}
