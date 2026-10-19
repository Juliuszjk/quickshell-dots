pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import ".."
import "../../../services"
import "../../../theme.js" as Theme

Item {
    id: root

    required property var barPalette

    signal requestSettingsOpen(int tabIndex)

    property string activeMenu: ""

    readonly property bool menuOpen:    activeMenu !== "" || networkMenu.open || bluetoothMenu.open
    readonly property bool btEnabled:   Bluetooth.defaultAdapter?.enabled ?? false
    readonly property bool btConnected: [...Bluetooth.devices.values].some(d => d.connected)

    // Option A: Monitor activeEthernet to trigger Hard Switch
    readonly property bool hasEthernet: Network.activeEthernet !== null && Network.activeEthernet.connected

    readonly property string networkIcon: {
        if (Network.hotspotActive) return "󰀂"
        if (hasEthernet) return "󰈀"
        if (!Network.wifiEnabled) return "󰤭"
        const active = Network.active
        if (!active) return "󰤨"
        const s = active.strength
        if (s > 75) return "󰤨"
        if (s > 50) return "󰤥"
        return "󰤢"
    }

    readonly property string btIcon: {
        if (!btEnabled) return "󰂲"
        if (btConnected) return "󰂱"
        return "󰂯"
    }

    readonly property color networkColor: {
        if (Network.hotspotActive || hasEthernet) return barPalette.accent
        if (!Network.wifiEnabled) return Theme.fgMuted
        return Network.active ? barPalette.accent : barPalette.textPrimary
    }

    readonly property color btColor: !btEnabled ? Theme.fgMuted
        : (btConnected ? barPalette.accent : barPalette.textPrimary)

    implicitWidth:  pillContainer.width
    implicitHeight: pillContainer.height

    // Hard switch logic: Disable Wi-Fi if Ethernet is connected, enable when disconnected
    // (skipped while the hotspot runs, since it shares Ethernet over Wi-Fi)
    Connections {
        target: Network
        function onActiveEthernetChanged() {
            if (Network.hotspotActive || Network.hotspotBusy) return
            if (root.hasEthernet && Network.wifiEnabled) {
                Network.enableWifi(false)
            } else if (!root.hasEthernet && !Network.wifiEnabled) {
                Network.enableWifi(true)
            }
        }
        function onHotspotActiveChanged() {
            if (!Network.hotspotActive && !Network.hotspotBusy && root.hasEthernet && Network.wifiEnabled)
                Network.enableWifi(false)
        }
    }

    NetworkMenu {
        id: networkMenu
        barPalette:  root.barPalette
        anchorItem:  pillContainer
        triggerItem: root.activeMenu === "network" ? pillContainer : null
        onRequestClose: if (root.activeMenu === "network") root.activeMenu = ""
        // Network tab = index 1
        onRequestSettingsOpen: root.requestSettingsOpen(1)
    }

    BluetoothMenu {
        id: bluetoothMenu
        barPalette:  root.barPalette
        anchorItem:  pillContainer
        triggerItem: root.activeMenu === "bt" ? pillContainer : null
        onRequestClose: if (root.activeMenu === "bt") root.activeMenu = ""
        // Bluetooth tab = index 2
        onRequestSettingsOpen: root.requestSettingsOpen(2)
    }

    Rectangle {
        id: pillContainer
        height: 34
        width:  pillRow.implicitWidth + 20
        color:  "transparent"

        Item {
            anchors.fill: parent
            clip: true

            Rectangle {
                width:  parent.width
                height: root.menuOpen ? parent.height + 17 : parent.height
                radius: 17
                color:  root.barPalette.bg
                Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
            }
        }

        HoverHandler {
            id: pillHover
            onHoveredChanged: {
                if (!hovered) {
                    if (root.activeMenu === "network") networkMenu.scheduleClose()
                    else if (root.activeMenu === "bt") bluetoothMenu.scheduleClose()
                }
            }
        }

        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 0

            Item {
                id: networkTrigger
                width: 32; height: 34

                Text {
                    anchors.centerIn: parent
                    text:            root.networkIcon
                    font.family:     Theme.iconFont
                    font.pixelSize:  16
                    color:           root.networkColor
                }

                scale: networkHover.hovered || root.activeMenu === "network" ? 1.10 : 1.0
                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }

                HoverHandler {
                    id: networkHover
                    onHoveredChanged: {
                        if (hovered) {
                            root.activeMenu = "network"
                            networkMenu.cancelClose()
                        } else if (root.activeMenu === "network") {
                            networkMenu.scheduleClose()
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: { root.activeMenu = "network"; networkMenu.cancelClose() }
                }
            }

            Rectangle {
                width: 1; height: 16
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.border
                opacity: 0.55
            }

            Item {
                id: btTrigger
                width: 32; height: 34

                Text {
                    anchors.centerIn: parent
                    text:           root.btIcon
                    font.family:    Theme.iconFont
                    font.pixelSize: 16
                    color:          root.btColor
                }

                scale: btHover.hovered || root.activeMenu === "bt" ? 1.10 : 1.0
                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }

                HoverHandler {
                    id: btHover
                    onHoveredChanged: {
                        if (hovered) {
                            root.activeMenu = "bt"
                            bluetoothMenu.cancelClose()
                        } else if (root.activeMenu === "bt") {
                            bluetoothMenu.scheduleClose()
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: { root.activeMenu = "bt"; bluetoothMenu.cancelClose() }
                }
            }
        }
    }
}
