pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property list<AccessPoint> networks: []
    readonly property AccessPoint active: networks.find(n => n.active) ?? null
    property bool wifiEnabled: true
    readonly property bool scanning: Nmcli.scanning
    property list<var> ethernetDevices: []
    readonly property var activeEthernet: ethernetDevices.find(d => d.connected) ?? null
    property int ethernetDeviceCount: 0
    property bool ethernetProcessRunning: false
    property var ethernetDeviceDetails: null
    property var wirelessDeviceDetails: null
    property var pendingConnection: null
    property list<string> savedConnections: []
    property list<string> savedConnectionSsids: []

    // Hotspot uses the saved NetworkManager profile "Hotspot" (shared IPv4, ufw rules for the Wi-Fi interface already in place)
    readonly property string hotspotConnection: "Hotspot"
    property bool hotspotActive: false
    property bool hotspotBusy: false
    property string hotspotSsid: ""
    readonly property bool hotspotAvailable: hotspotSsid.length > 0
    // [{ mac, ip, hostname, signal, connectedTime, rxBytes, txBytes, rxRate, txRate }]
    property var hotspotClients: []
    property var _hotspotPrevSample: ({})

    signal connectionFailed(string ssid)

    function enableWifi(enabled: bool): void {
        Nmcli.enableWifi(enabled, result => {
            if (result.success) {
                root.getWifiStatus();
                Nmcli.getNetworks(() => {
                    syncNetworksFromNmcli();
                });
            }
        });
    }

    function toggleWifi(): void {
        Nmcli.toggleWifi(result => {
            if (result.success) {
                root.getWifiStatus();
                Nmcli.getNetworks(() => {
                    syncNetworksFromNmcli();
                });
            }
        });
    }

    function rescanWifi(): void {
        Nmcli.rescanWifi();
    }

    function connectToNetwork(ssid: string, password: string, bssid: string, callback: var): void {
        if (callback) {
            const hasBssid = bssid !== undefined && bssid !== null && bssid.length > 0;
            root.pendingConnection = {
                ssid: ssid,
                bssid: hasBssid ? bssid : "",
                callback: callback
            };
        }

        Nmcli.connectToNetwork(ssid, password, bssid, result => {
            if (result && result.success) {
                if (callback) callback(result);
                root.pendingConnection = null;
            } else if (result && result.needsPassword) {
                if (callback) callback(result);
            } else {
                if (result && result.error) {
                    root.connectionFailed(ssid);
                }
                if (callback) callback(result);
                root.pendingConnection = null;
            }
        });
    }

    function connectToNetworkWithPasswordCheck(ssid: string, isSecure: bool, callback: var, bssid: string): void {
        const hasBssid = bssid !== undefined && bssid !== null && bssid.length > 0;
        root.pendingConnection = {
            ssid: ssid,
            bssid: hasBssid ? bssid : "",
            callback: callback
        };
        Nmcli.connectToNetworkWithPasswordCheck(ssid, isSecure, result => {
            if (result && result.success) {
                if (callback) callback(result);
                root.pendingConnection = null;
            } else if (result && result.needsPassword) {
                if (callback) callback(result);
            } else {
                if (result && result.error) {
                    root.connectionFailed(ssid);
                }
                if (callback) callback(result);
                root.pendingConnection = null;
            }
        }, bssid);
    }

    function disconnectFromNetwork(): void {
        Nmcli.disconnectFromNetwork();
        Qt.callLater(() => {
            Nmcli.getNetworks(() => {
                syncNetworksFromNmcli();
            });
        }, 500);
    }

    function forgetNetwork(ssid: string): void {
        Nmcli.forgetNetwork(ssid, result => {
            if (result.success) {
                Qt.callLater(() => {
                    Nmcli.getNetworks(() => {
                        syncNetworksFromNmcli();
                    });
                }, 500);
            }
        });
    }

    function syncNetworksFromNmcli(): void {
        const rNetworks = root.networks;
        const nNetworks = Nmcli.networks;

        const existingMap = new Map();
        for (const rn of rNetworks) {
            const key = `${rn.frequency}:${rn.ssid}:${rn.bssid}`;
            existingMap.set(key, rn);
        }

        const newMap = new Map();
        for (const nn of nNetworks) {
            const key = `${nn.frequency}:${nn.ssid}:${nn.bssid}`;
            newMap.set(key, nn);
        }

        for (const [key, network] of existingMap) {
            if (!newMap.has(key)) {
                const index = rNetworks.indexOf(network);
                if (index >= 0) {
                    rNetworks.splice(index, 1);
                    network.destroy();
                }
            }
        }

        for (const [key, nNetwork] of newMap) {
            const existing = existingMap.get(key);
            if (existing) {
                existing.lastIpcObject = nNetwork.lastIpcObject;
            } else {
                rNetworks.push(apComp.createObject(root, {
                    lastIpcObject: nNetwork.lastIpcObject
                }));
            }
        }
    }

    function hasSavedProfile(ssid: string): bool {
        return Nmcli.hasSavedProfile(ssid);
    }

    function getWifiStatus(): void {
        Nmcli.getWifiStatus(enabled => {
            root.wifiEnabled = enabled;
        });
    }

    function getHotspotStatus(): void {
        hotspotStatusProc.running = true;
    }

    function setHotspot(enabled: bool): void {
        if (root.hotspotBusy) return;
        root.hotspotBusy = true;
        hotspotToggleProc.command = enabled
            ? ["sh", "-c", `nmcli radio wifi on && sleep 2 && nmcli connection up '${root.hotspotConnection}'`]
            : ["nmcli", "connection", "down", root.hotspotConnection];
        hotspotToggleProc.running = true;
    }

    function toggleHotspot(): void {
        setHotspot(!root.hotspotActive);
    }

    function parseHotspotClients(text: string): var {
        const [stationText, neighText, leaseText] = text.split("---SEP---");
        const ips = {};
        for (const line of (neighText || "").split("\n")) {
            const m = line.match(/^(\S+) lladdr (\S+)/);
            if (m) ips[m[2].toLowerCase()] = m[1];
        }
        // Latest DHCPACK per MAC wins: "DHCPACK(wlan0) <ip> <mac> [hostname]"
        const names = {};
        for (const line of (leaseText || "").split("\n")) {
            const m = line.match(/DHCPACK\(\S+\) (\S+) (\S+)(?: (\S+))?/);
            if (m) {
                names[m[2].toLowerCase()] = m[3] || "";
                if (!ips[m[2].toLowerCase()]) ips[m[2].toLowerCase()] = m[1];
            }
        }
        const clients = [];
        let cur = null;
        for (const line of (stationText || "").split("\n")) {
            const st = line.match(/^Station (\S+)/);
            if (st) {
                cur = { mac: st[1].toLowerCase(), signal: 0, connectedTime: 0, rxBytes: 0, txBytes: 0 };
                clients.push(cur);
                continue;
            }
            if (!cur) continue;
            const kv = line.trim().match(/^([a-z ]+):\s+(-?\d+)/);
            if (!kv) continue;
            if (kv[1] === "signal") cur.signal = parseInt(kv[2]);
            else if (kv[1] === "connected time") cur.connectedTime = parseInt(kv[2]);
            else if (kv[1] === "rx bytes") cur.rxBytes = parseInt(kv[2]);
            else if (kv[1] === "tx bytes") cur.txBytes = parseInt(kv[2]);
        }
        for (const c of clients) {
            c.ip = ips[c.mac] || "";
            c.hostname = names[c.mac] || "";
        }
        return clients.sort((a, b) => a.connectedTime - b.connectedTime);
    }

    function formatBytes(bytes: real): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (bytes >= 1024 && i < units.length - 1) { bytes /= 1024; i++; }
        return `${bytes.toFixed(i > 1 ? 1 : 0)} ${units[i]}`;
    }

    function formatDuration(seconds: int): string {
        const h = Math.floor(seconds / 3600);
        const m = Math.floor((seconds % 3600) / 60);
        if (h > 0) return `${h}h ${m}m`;
        if (m > 0) return `${m}m`;
        return `${seconds}s`;
    }

    function getEthernetDevices(): void {
        root.ethernetProcessRunning = true;
        Nmcli.getEthernetInterfaces(interfaces => {
            root.ethernetDevices = Nmcli.ethernetDevices;
            root.ethernetDeviceCount = Nmcli.ethernetDevices.length;
            root.ethernetProcessRunning = false;
        });
    }

    function connectEthernet(connectionName: string, interfaceName: string): void {
        Nmcli.connectEthernet(connectionName, interfaceName, result => {
            if (result.success) {
                getEthernetDevices();
                Qt.callLater(() => {
                    const activeDevice = root.ethernetDevices.find(function (d) {
                        return d.connected;
                    });
                    if (activeDevice && activeDevice.interface) {
                        updateEthernetDeviceDetails(activeDevice.interface);
                    }
                }, 1000);
            }
        });
    }

    function disconnectEthernet(connectionName: string): void {
        Nmcli.disconnectEthernet(connectionName, result => {
            if (result.success) {
                getEthernetDevices();
                Qt.callLater(() => {
                    root.ethernetDeviceDetails = null;
                });
            }
        });
    }

    function updateEthernetDeviceDetails(interfaceName: string): void {
        Nmcli.getEthernetDeviceDetails(interfaceName, details => {
            root.ethernetDeviceDetails = details;
        });
    }

    function updateWirelessDeviceDetails(): void {
        Nmcli.getWirelessDeviceDetails("", details => {
            root.wirelessDeviceDetails = details;
        });
    }

    function cidrToSubnetMask(cidr: string): string {
        const cidrNum = parseInt(cidr);
        if (isNaN(cidrNum) || cidrNum < 0 || cidrNum > 32) return "";
        const mask = (0xffffffff << (32 - cidrNum)) >>> 0;
        const octets = [(mask >>> 24) & 0xff, (mask >>> 16) & 0xff, (mask >>> 8) & 0xff, mask & 0xff];
        return octets.join(".");
    }

    Component.onCompleted: {
        Qt.callLater(() => {
            getEthernetDevices();
        });
        Nmcli.loadSavedConnections(() => {
            root.savedConnections = Nmcli.savedConnections;
            root.savedConnectionSsids = Nmcli.savedConnectionSsids;
        });
        Nmcli.getWifiStatus(enabled => {
            root.wifiEnabled = enabled;
        });
        getHotspotStatus();
        Qt.callLater(() => {
            syncNetworksFromNmcli();
        }, 100);
    }

    Connections {
        function onSavedConnectionsChanged() {
            root.savedConnections = Nmcli.savedConnections;
        }
        function onSavedConnectionSsidsChanged() {
            root.savedConnectionSsids = Nmcli.savedConnectionSsids;
        }
        target: Nmcli
    }

    Timer {
        id: monitorDebounce
        interval: 200
        onTriggered: {
            Nmcli.getNetworks(() => {
                syncNetworksFromNmcli();
            });
            getEthernetDevices();
            getHotspotStatus();
            getWifiStatus();
        }
    }

    Process {
        id: hotspotStatusProc
        // First line: hotspot SSID (empty if profile missing), then active connection names
        command: ["sh", "-c", `nmcli -g 802-11-wireless.ssid connection show '${root.hotspotConnection}' 2>/dev/null | head -1; echo; nmcli -t -f NAME connection show --active`]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                root.hotspotSsid = lines[0].trim();
                if (!hotspotToggleProc.running) root.hotspotBusy = false;
                root.hotspotActive = lines.slice(1).includes(root.hotspotConnection);
                if (!root.hotspotActive) root.hotspotClients = [];
            }
        }
    }

    Timer {
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: root.hotspotActive
        onTriggered: hotspotClientsProc.running = true
    }

    Process {
        id: hotspotClientsProc
        // Associated stations, their IPs, and hostnames from NetworkManager's dnsmasq DHCP log
        command: ["sh", "-c", `iw dev ${Hardware.wifiIface} station dump 2>/dev/null; echo ---SEP---; ip -4 neigh show dev ${Hardware.wifiIface}; echo ---SEP---; journalctl -b --no-pager -o cat -t dnsmasq-dhcp --grep DHCPACK -n 300 2>/dev/null`]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.hotspotActive) {
                    root.hotspotClients = [];
                    return;
                }
                // Bytes/s from the delta against the previous poll
                const now = Date.now();
                const clients = root.parseHotspotClients(text);
                const sample = {};
                for (const c of clients) {
                    const prev = root._hotspotPrevSample[c.mac];
                    const dt = prev ? (now - prev.time) / 1000 : 0;
                    c.rxRate = dt > 0 ? Math.max(0, (c.rxBytes - prev.rxBytes) / dt) : 0;
                    c.txRate = dt > 0 ? Math.max(0, (c.txBytes - prev.txBytes) / dt) : 0;
                    sample[c.mac] = { time: now, rxBytes: c.rxBytes, txBytes: c.txBytes };
                }
                root._hotspotPrevSample = sample;
                root.hotspotClients = clients;
            }
        }
    }

    Process {
        id: hotspotToggleProc
        onExited: {
            root.getWifiStatus();
            root.getHotspotStatus();
        }
    }

    Process {
        running: true
        command: ["nmcli", "m"]
        stdout: SplitParser {
            onRead: monitorDebounce.start()
        }
    }

    Component {
        id: apComp
        AccessPoint {}
    }

    component AccessPoint: QtObject {
        required property var lastIpcObject
        readonly property string ssid: lastIpcObject.ssid
        readonly property string bssid: lastIpcObject.bssid
        readonly property int strength: lastIpcObject.strength
        readonly property int frequency: lastIpcObject.frequency
        readonly property bool active: lastIpcObject.active
        readonly property string security: lastIpcObject.security
        readonly property bool isSecure: security.length > 0
    }
}
