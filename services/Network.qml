pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// Network — single source of truth for Wi-Fi and Ethernet, backed by native
// Quickshell.Networking (NetworkManager over D-Bus). `networks` holds the native
// WifiNetwork objects (name, signalStrength 0–1, security, known, connected, state);
// use the helpers below instead of reading the enums in views.
// Things the native API doesn't cover stay on nmcli: the hotspot, editing saved
// profiles (Settings → Advanced) and adding a new profile with options.
// Views that show the network list call holdScan()/releaseScan(): NetworkManager
// only reports nearby networks while its scanner is on.

Singleton {
    id: root

    // ── DEVICES ───────────────────────────────────────────────────────────────
    readonly property var devices:     Networking.devices.values
    readonly property var wifiDevice:  devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDevice: devices.find(d => d.type === DeviceType.Wired) ?? null

    readonly property bool   wifiEnabled:  Networking.wifiEnabled
    readonly property bool   hasEthernet:  wiredDevice?.connected ?? false
    // Cable plugged in, NetworkManager still setting it up (DHCP…); shown in the bar
    // right away, while the Ethernet → Wi-Fi rule waits for hasEthernet
    readonly property bool   ethernetConnecting: wiredDevice?.state === ConnectionState.Connecting
    readonly property string ethernetName: wiredDevice?.network?.name || "Ethernet"

    // ── WI-FI NETWORKS ────────────────────────────────────────────────────────
    readonly property var networks: wifiDevice ? wifiDevice.networks.values.filter(n => n.name.length > 0) : []
    readonly property var active:   networks.find(n => n.connected) ?? null

    function strengthOf(n)   { return n ? Math.round(n.signalStrength * 100) : 0 }
    // Wi-Fi glyph for a signal strength in percent (bar, menus, Settings)
    function signalIcon(p)   { return p >= 80 ? "󰤨" : p >= 60 ? "󰤥" : p >= 40 ? "󰤢" : p >= 20 ? "󰤟" : "󰤯" }
    function isConnecting(n) { return n ? n.state === ConnectionState.Connecting : false }
    function isSecure(n)     { return n ? n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe : false }
    function isEnterprise(n) {
        return n ? [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192,
                    WifiSecurityType.DynamicWep, WifiSecurityType.Leap].includes(n.security) : false
    }
    function securityText(n) {
        if (!n) return ""
        if (!root.isSecure(n)) return "Open"
        return WifiSecurityType.toString(n.security)
    }

    // ── SCANNING ──────────────────────────────────────────────────────────────
    property var _scanHolders: []
    // nmcli only requests the scan and returns at once; NetworkManager scans for a few
    // seconds in the background, so `scanning` stays on for that long
    readonly property bool scanning: rescanProc.running || scanWindow.running

    function holdScan(holder) {
        if (!root._scanHolders.includes(holder)) root._scanHolders = [...root._scanHolders, holder]
    }
    function releaseScan(holder) { root._scanHolders = root._scanHolders.filter(h => h !== holder) }
    function rescanWifi() {
        if (root.scanning) return
        rescanProc.running = true
        scanWindow.restart()
    }

    Timer { id: scanWindow; interval: 4000 }

    Binding {
        when:     root.wifiDevice !== null
        target:   root.wifiDevice
        property: "scannerEnabled"
        value:    root._scanHolders.length > 0
    }

    Process {
        id: rescanProc
        command: ["nmcli", "device", "wifi", "rescan"]
    }

    // ── ACTIONS ───────────────────────────────────────────────────────────────
    function enableWifi(on)            { Networking.wifiEnabled = on }
    function toggleWifi()              { Networking.wifiEnabled = !Networking.wifiEnabled }
    function connect(n)                { if (n) n.connect() }
    function connectWithPassword(n, p) { if (n) n.connectWithPsk(p) }
    function disconnect(n)             { const t = n ?? root.active; if (t) t.disconnect() }
    function forget(n)                 { if (n) n.forget() }

    // ── ETHERNET ↔ WI-FI ──────────────────────────────────────────────────────
    // The user's chosen rule (the only automatic radio change): plugging in
    // Ethernet turns Wi-Fi off, unplugging turns it back on. Skipped while the
    // hotspot runs, since it shares Ethernet over Wi-Fi.
    // Until the first hotspot check the change is only noted, then replayed by it.
    onHasEthernetChanged: {
        if (!root._hotspotChecked) { root._ethernetRulePending = true; return }
        root.applyEthernetRule()
    }

    function applyEthernetRule() {
        if (root.hotspotActive || root.hotspotBusy) return
        if (root.hasEthernet && root.wifiEnabled)        root.enableWifi(false)
        else if (!root.hasEthernet && !root.wifiEnabled) root.enableWifi(true)
    }

    // At startup the rule above has no change to react to: shutting down on Ethernet
    // (Wi-Fi off, saved by NetworkManager) and booting without the cable left Wi-Fi off.
    // Give the cable time to come up, then apply the unplugged half of the rule once.
    // Only right after boot: a shell restart must not undo Wi-Fi the user turned off.
    Timer {
        running:  true
        interval: 10000
        onTriggered: bootCheck.running = true
    }

    Process {
        id: bootCheck
        command: ["sh", "-c", "[ $(cut -d. -f1 /proc/uptime) -lt 180 ]"]
        onExited: code => {
            if (code !== 0) return
            if (root.hotspotActive || root.hotspotBusy || root.hasEthernet || root.ethernetConnecting) return
            if (!root.wifiEnabled) root.enableWifi(true)
        }
    }

    // ── SAVED PROFILES (nmcli) ────────────────────────────────────────────────
    // Profiles are looked up by SSID, since a profile's name can differ from it.
    // Answers once the exit code, the full stdout and stderr are in
    component NmcliCall: Process {
        id: call
        property var    callback: null
        property int    _code:    -1
        property string _output:  ""
        property string _error:   ""
        property bool   _read:    false
        property bool   _errRead: false

        function _finish() {
            if (call._code < 0 || !call._read || !call._errRead) return
            if (call.callback) call.callback({ success: call._code === 0, code: call._code, output: call._output, error: call._error.trim() })
            call.destroy()
        }

        stdout: StdioCollector { onStreamFinished: { call._output = text; call._read = true; call._finish() } }
        stderr: StdioCollector { onStreamFinished: { call._error = text; call._errRead = true; call._finish() } }
        onExited: code => { call._code = code; call._finish() }
    }
    Component { id: nmcliCall; NmcliCall {} }

    function run(args, callback) {
        const proc = nmcliCall.createObject(root, { command: args, callback: callback })
        proc.running = true
    }

    // callback(uuid) — "" when no Wi-Fi profile has this SSID
    function findProfile(ssid, callback) {
        root.run(["sh", "-c", `nmcli -t -f UUID,TYPE connection show | while IFS=: read -r uuid type; do
            [ "$type" = 802-11-wireless ] || continue
            [ "$(nmcli -g 802-11-wireless.ssid connection show "$uuid")" = "$1" ] && echo "$uuid" && break
        done`, "sh", ssid], r => callback(r.output.trim()))
    }

    // callback(details or null): bssid, securityType, eapAuth, eapInner, eapUser,
    // ipv4Method, ipv4Dns, ipv6Method, autoconnect
    function getAdvancedProfile(ssid, callback) {
        root.findProfile(ssid, uuid => {
            if (!uuid) { callback(null); return }
            root.run(["nmcli", "-t", "connection", "show", uuid], r => {
                callback(r.success ? root._parseProfile(r.output) : null)
            })
        })
    }

    function _parseProfile(output) {
        const d = {
            bssid: "", securityType: "None", eapAuth: "", eapInner: "", eapUser: "",
            ipv4Method: "auto", ipv4Dns: "", ipv6Method: "auto", autoconnect: true
        }
        for (const line of output.trim().split("\n")) {
            const i = line.indexOf(":")
            if (i < 0) continue
            const key   = line.slice(0, i).trim()
            const value = line.slice(i + 1).trim()
            if      (key === "802-11-wireless.bssid" && value !== "--") d.bssid = value
            else if (key === "802-11-wireless-security.key-mgmt") {
                if (value.includes("wpa-psk"))                             d.securityType = "WPA/WPA2 Personal"
                else if (value.includes("8021x") || value.includes("wpa-eap")) d.securityType = "WPA/WPA2 Enterprise"
            }
            else if (key === "802-1x.eap")                       d.eapAuth    = value
            else if (key === "802-1x.phase2-auth")               d.eapInner   = value
            else if (key === "802-1x.identity")                  d.eapUser    = value
            else if (key === "ipv4.method")                      d.ipv4Method = value
            else if (key === "ipv4.dns" && value !== "--")       d.ipv4Dns    = value
            else if (key === "ipv6.method")                      d.ipv6Method = value
            else if (key === "connection.autoconnect")           d.autoconnect = value === "yes"
        }
        return d
    }

    // callback({ uuid, settings }): every "setting.property" of the profile for `ssid`
    // as nmcli prints it (secrets read "<hidden>"); uuid is "" when nothing is saved
    function getProfileSettings(ssid, callback) {
        root.findProfile(ssid, uuid => {
            if (!uuid) { callback({ uuid: "", settings: {} }); return }
            root.run(["nmcli", "-t", "connection", "show", uuid], r => {
                const settings = {}
                if (r.success) for (const line of r.output.split("\n")) {
                    const i = line.indexOf(":")
                    if (i > 0) settings[line.slice(0, i)] = line.slice(i + 1)
                }
                callback({ uuid: uuid, settings: settings })
            })
        })
    }

    // Writes `pairs` (flat [property, value, …], only what the user changed) to the
    // profile, or creates it when `uuid` is "", then removes whole `removals` settings
    // (dropping one beforehand fails verification) and reconnects when asked.
    // Stops at the first failing step and hands its result to callback. With
    // `reconnect` it answers only after `connection up` finishes, so a network that
    // rejects the new settings shows its error instead of a false success. The wait
    // is capped at 30 s (nmcli's default is 90 s); a timeout (exit 3) counts as
    // saved, since NetworkManager keeps activating (a slow 802.1X handshake).
    function saveProfileSettings(uuid, ssid, pairs, removals, reconnect, callback) {
        const id = uuid || ssid
        const steps = []
        if (!uuid)             steps.push(["nmcli", "connection", "add", "type", "wifi", "con-name", ssid,
                                           "ifname", Hardware.wifiIface, "ssid", ssid, ...pairs])
        else if (pairs.length) steps.push(["nmcli", "connection", "modify", uuid, ...pairs])
        for (const s of removals) steps.push(["nmcli", "connection", "modify", id, "remove", s])

        const next = () => {
            const args = steps.shift()
            if (!args) {
                if (!reconnect) { callback({ success: true, output: "" }); return }
                root.run(["nmcli", "--wait", "30", "connection", "up", id], r => callback(r.success || r.code === 3 ? r : {
                    success: false, output: r.output,
                    error: "Saved, but connecting failed: " + (r.error.replace(/^Error:\s*/, "") || "nmcli exited with an error")
                }))
                return
            }
            root.run(args, r => r.success ? next() : callback(r))
        }
        next()
    }

    // Saved network: only touches autoconnect when it differs, then connects natively
    function connectSaved(n, autoconnect) {
        root.getAdvancedProfile(n.name, d => {
            if (d && d.autoconnect !== autoconnect) {
                root.findProfile(n.name, uuid => {
                    root.run(["nmcli", "connection", "modify", uuid, "connection.autoconnect", autoconnect ? "yes" : "no"],
                             () => n.connect())
                })
            } else {
                n.connect()
            }
        })
    }

    // New network with options: creates the profile, then brings it up
    function connectNew(n, password, autoconnect) {
        const args = ["nmcli", "connection", "add", "type", "wifi", "con-name", n.name, "ifname", Hardware.wifiIface,
                      "ssid", n.name, "connection.autoconnect", autoconnect ? "yes" : "no"]
        if (password) args.push("wifi-sec.key-mgmt", "wpa-psk", "wifi-sec.psk", password)
        root.run(args, r => { if (r.success) root.run(["nmcli", "connection", "up", n.name], () => {}) })
    }

    // ── HOTSPOT ───────────────────────────────────────────────────────────────
    // Uses the saved NetworkManager profile "Hotspot" (shared IPv4, ufw rules for the
    // Wi-Fi interface already in place). Active = the Wi-Fi device runs in AP mode.
    readonly property string hotspotConnection: "Hotspot"
    // With the iwd backend NetworkManager reports AP mode only while activating, then
    // unknown; so the active "Hotspot" profile on the Wi-Fi device decides as well
    readonly property bool   hotspotActive:     wifiDevice?.mode === WifiDeviceMode.AccessPoint || _hotspotUp
    readonly property bool   hotspotBusy:       hotspotToggleProc.running
    property bool _hotspotUp: false
    property bool _hotspotChecked: false        // the Ethernet rule waits for the first check
    property bool _ethernetRulePending: false   // a cable change seen before that check
    property bool _hotspotConfirmed: false      // hotspotCheck's last answer, not the optimistic one
    property string hotspotSsid: ""
    readonly property bool   hotspotAvailable:  hotspotSsid.length > 0
    // [{ mac, ip, hostname, signal, connectedTime, rxBytes, txBytes, rxRate, txRate }]
    property var hotspotClients: []
    property var _hotspotPrevSample: ({})

    // Hotspot off: clear its clients and re-check. With iwd the AP mode flag drops right
    // after activation, so only hotspotCheck may confirm the hotspot really stopped
    // (and then, back on Ethernet, turn Wi-Fi off).
    onHotspotActiveChanged: {
        if (root.hotspotActive) return
        root.hotspotClients = []
        hotspotCheckDelay.restart()
    }

    function setHotspot(enabled) {
        if (root.hotspotBusy) return
        hotspotToggleProc.command = enabled
            ? ["sh", "-c", `nmcli radio wifi on && sleep 2 && nmcli connection up '${root.hotspotConnection}'`]
            : ["nmcli", "connection", "down", root.hotspotConnection]
        root._hotspotUp = enabled   // show the target state at once; hotspotCheck confirms it
        hotspotToggleProc.running = true
    }

    function toggleHotspot() { setHotspot(!root.hotspotActive) }

    Process {
        id: hotspotToggleProc
        onExited: hotspotCheckDelay.restart()
    }

    // Re-read the active profiles whenever the Wi-Fi device changes state
    Connections {
        target: root.wifiDevice
        function onStateChanged() { hotspotCheckDelay.restart() }
    }

    Timer {
        id: hotspotCheckDelay
        interval: 300
        running: true
        onTriggered: hotspotCheck.running ? restart() : hotspotCheck.running = true
    }

    Process {
        id: hotspotCheck
        command: ["nmcli", "-t", "-f", "NAME,DEVICE", "connection", "show", "--active"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Mid-toggle the answer is stale; the toggle's exit runs a fresh check
                if (root.hotspotBusy) return
                const up = text.split("\n").includes(`${root.hotspotConnection}:${Hardware.wifiIface}`)
                const stopped = root._hotspotConfirmed && !up   // a hotspot that really ran
                root._hotspotConfirmed = up
                root._hotspotUp = up
                if (!root._hotspotChecked) {
                    root._hotspotChecked = true
                    if (root._ethernetRulePending) root.applyEthernetRule()
                }
                if (stopped && !root.hotspotActive && root.hasEthernet && root.wifiEnabled) root.enableWifi(false)
            }
        }
    }

    Process {
        running: true
        command: ["nmcli", "-g", "802-11-wireless.ssid", "connection", "show", root.hotspotConnection]
        stdout: StdioCollector { onStreamFinished: root.hotspotSsid = text.split("\n")[0].trim() }
    }

    Timer {
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: root.hotspotActive && !root.hotspotBusy
        onTriggered: hotspotClientsProc.running = true
    }

    Process {
        id: hotspotClientsProc
        // Associated stations, their IPs, and hostnames from NetworkManager's dnsmasq DHCP log
        command: ["sh", "-c", `iw dev ${Hardware.wifiIface} station dump 2>/dev/null; echo ---SEP---; ip -4 neigh show dev ${Hardware.wifiIface}; echo ---SEP---; journalctl -b --no-pager -o cat -t dnsmasq-dhcp --grep DHCPACK -n 300 2>/dev/null`]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.hotspotActive) {
                    root.hotspotClients = []
                    return
                }
                // Bytes/s from the delta against the previous poll
                const now = Date.now()
                const clients = root.parseHotspotClients(text)
                const sample = {}
                for (const c of clients) {
                    const prev = root._hotspotPrevSample[c.mac]
                    const dt = prev ? (now - prev.time) / 1000 : 0
                    c.rxRate = dt > 0 ? Math.max(0, (c.rxBytes - prev.rxBytes) / dt) : 0
                    c.txRate = dt > 0 ? Math.max(0, (c.txBytes - prev.txBytes) / dt) : 0
                    sample[c.mac] = { time: now, rxBytes: c.rxBytes, txBytes: c.txBytes }
                }
                root._hotspotPrevSample = sample
                root.hotspotClients = clients
            }
        }
    }

    function parseHotspotClients(text) {
        const [stationText, neighText, leaseText] = text.split("---SEP---")
        const ips = {}
        for (const line of (neighText || "").split("\n")) {
            const m = line.match(/^(\S+) lladdr (\S+)/)
            if (m) ips[m[2].toLowerCase()] = m[1]
        }
        // Latest DHCPACK per MAC wins: "DHCPACK(<iface>) <ip> <mac> [hostname]"
        const names = {}
        for (const line of (leaseText || "").split("\n")) {
            const m = line.match(/DHCPACK\(\S+\) (\S+) (\S+)(?: (\S+))?/)
            if (m) {
                names[m[2].toLowerCase()] = m[3] || ""
                if (!ips[m[2].toLowerCase()]) ips[m[2].toLowerCase()] = m[1]
            }
        }
        const clients = []
        let cur = null
        for (const line of (stationText || "").split("\n")) {
            const st = line.match(/^Station (\S+)/)
            if (st) {
                cur = { mac: st[1].toLowerCase(), signal: 0, connectedTime: 0, rxBytes: 0, txBytes: 0 }
                clients.push(cur)
                continue
            }
            if (!cur) continue
            const kv = line.trim().match(/^([a-z ]+):\s+(-?\d+)/)
            if (!kv) continue
            if (kv[1] === "signal") cur.signal = parseInt(kv[2])
            else if (kv[1] === "connected time") cur.connectedTime = parseInt(kv[2])
            else if (kv[1] === "rx bytes") cur.rxBytes = parseInt(kv[2])
            else if (kv[1] === "tx bytes") cur.txBytes = parseInt(kv[2])
        }
        for (const c of clients) {
            c.ip = ips[c.mac] || ""
            c.hostname = names[c.mac] || ""
        }
        return clients.sort((a, b) => a.connectedTime - b.connectedTime)
    }

    // ── FORMATTING ────────────────────────────────────────────────────────────
    function formatBytes(bytes) {
        const units = ["B", "KB", "MB", "GB", "TB"]
        let i = 0
        while (bytes >= 1024 && i < units.length - 1) { bytes /= 1024; i++ }
        return `${bytes.toFixed(i > 1 ? 1 : 0)} ${units[i]}`
    }

    function formatDuration(seconds) {
        const h = Math.floor(seconds / 3600)
        const m = Math.floor((seconds % 3600) / 60)
        if (h > 0) return `${h}h ${m}m`
        if (m > 0) return `${m}m`
        return `${seconds}s`
    }
}
