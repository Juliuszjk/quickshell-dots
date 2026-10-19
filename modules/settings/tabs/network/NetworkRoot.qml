import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property bool wifiEnabled: true
    property bool isScanning: false
    property var savedNetworks: []
    property var availableNetworks: []

    Process {
        id: cmdProcess
        onExited: function(exitCode) {
            refreshStatus()
        }
    }

    Process {
        id: fetchProcess
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SECURITY,SIGNAL,BSSID", "dev", "wifi"]
        running: false
        stdout: SplitParser {
            onRead: function(data) {
                parseNmcliOutput(data)
            }
        }
    }

    function runCmd(cmdArray) {
        cmdProcess.running = false
        cmdProcess.command = cmdArray
        cmdProcess.running = true
    }

    function refreshStatus() {
        // Zależnie od tego czy masz już integrację z Network.qml, 
        // to jest bazowy skrypt odpalający nmcli.
        isScanning = true
        fetchProcess.running = false
        fetchProcess.running = true
    }

    function scanNetworks() {
        // Rescan forces wpa_supplicant/iwd to look for new networks
        runCmd(["nmcli", "dev", "wifi", "rescan"])
    }

    function toggleWifi() {
        wifiEnabled = !wifiEnabled
        runCmd(["nmcli", "radio", "wifi", wifiEnabled ? "on" : "off"])
    }

    function connectToNetwork(net, password) {
        if (!net) return
        if (net.saved || password === "") {
            runCmd(["nmcli", "dev", "wifi", "connect", net.ssid])
        } else {
            runCmd(["nmcli", "dev", "wifi", "connect", net.ssid, "password", password])
        }
    }

    function disconnectNetwork(net) {
        if (!net) return
        runCmd(["nmcli", "dev", "disconnect", "wlan0"])
    }

    function forgetNetwork(net) {
        if (net) {
            runCmd(["nmcli", "connection", "delete", net.ssid])
        }
    }

    function parseNmcliOutput(rawData) {
        let lines = rawData.split('\n')
        let available = []
        let saved = [] // In a real scenario, cross-reference with `nmcli c` to determine exact saved state.

        lines.forEach(line => {
            if (line.trim() === "") return
            // Format: IN-USE:SSID:SECURITY:SIGNAL:BSSID
            // Note: nmcli escapes colons in SSIDs. Proper parsing might require regex if SSIDs contain colons.
            let parts = line.split(':')
            if (parts.length >= 4) {
                let isConnected = parts[0] === "*"
                let ssid = parts[1]
                let sec = parts[2]
                let sig = parseInt(parts[3])

                // Skip empty SSIDs unless you want to connect to hidden networks manually
                if(ssid === "") return

                let netObj = {
                    connected: isConnected,
                    ssid: ssid,
                    security: sec,
                    signal: sig,
                    saved: isConnected // Simplified: assume connected means saved for now. Query `nmcli c` for real saved list.
                }

                if (isConnected) {
                    saved.unshift(netObj)
                } else {
                    available.push(netObj)
                }
            }
        })

        availableNetworks = available
        savedNetworks = saved
        isScanning = false
    }

    function getWifiIcon(signalStrength) {
        if (signalStrength >= 80) return "󰤨"
        if (signalStrength >= 60) return "󰤥"
        if (signalStrength >= 40) return "󰤢"
        if (signalStrength >= 20) return "󰤟"
        return "󰤯"
    }
}
