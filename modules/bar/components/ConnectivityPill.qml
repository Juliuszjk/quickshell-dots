pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import ".."
import "../../../services" as Svc
import "../../../theme.js" as Theme

// ConnectivityPill — bar pill with the network (Wi-Fi / Ethernet / hotspot) and
// Bluetooth icons; each opens its dropdown menu. A dot on the network icon means
// Tailscale is up.

Item {
    id: root

    property Item overlay: null   // Bar's menu layer, where the dropdowns are drawn

    signal requestSettingsOpen(int tabIndex)

    property string activeMenu: ""

    readonly property bool btEnabled:   Svc.BluetoothService.enabled
    readonly property bool btConnected: Svc.BluetoothService.anyConnected

    readonly property bool hasEthernet:        Svc.Network.hasEthernet
    readonly property bool ethernetConnecting: Svc.Network.ethernetConnecting

    readonly property string networkIcon: {
        if (Svc.Network.hotspotActive) return "󰀂"
        if (hasEthernet || ethernetConnecting) return "󰈀"
        if (!Svc.Network.wifiEnabled) return "󰤭"
        const active = Svc.Network.active
        return active ? Svc.Network.signalIcon(Svc.Network.strengthOf(active)) : "󰤨"
    }

    readonly property string btIcon: {
        if (!btEnabled) return "󰂲"
        if (btConnected) return "󰂱"
        return "󰂯"
    }

    readonly property color networkColor: {
        if (Svc.Network.hotspotActive || hasEthernet) return Theme.accent
        if (ethernetConnecting) return Theme.fgMain   // plain until it's up
        if (!Svc.Network.wifiEnabled) return Theme.fgMuted
        return Svc.Network.active ? Theme.accent : Theme.fgMain
    }

    readonly property color btColor: !btEnabled ? Theme.fgMuted
        : (btConnected ? Theme.accent : Theme.fgMain)


    implicitWidth:  pillContainer.width
    implicitHeight: pillContainer.height

    NetworkMenu {
        id: networkMenu
                overlay:     root.overlay
        anchorItem:  pillContainer
        triggerItem: root.activeMenu === "network" ? pillContainer : null
        onRequestClose: if (root.activeMenu === "network") root.activeMenu = ""
        // Network tab = index 1
        onRequestSettingsOpen: root.requestSettingsOpen(1)
    }

    BluetoothMenu {
        id: bluetoothMenu
                overlay:     root.overlay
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

        // While a dropdown is shown it draws this background as part of its shape
        Rectangle {
            anchors.fill: parent
            radius:  height / 2
            color:   Svc.BarStyle.pillBg
            visible: !networkMenu.isVisible && !bluetoothMenu.isVisible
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
                    id: netIcon
                    anchors.centerIn: parent
                    text:            root.networkIcon
                    font.family:     Theme.iconFont
                    font.pixelSize:  16
                    color:           root.networkColor
                }

                // Tailscale is up
                Rectangle {
                    x:      netIcon.x + netIcon.width - 5
                    y:      netIcon.y + netIcon.height - 8
                    width:  7
                    height: 7
                    radius: 3.5
                    color:  Theme.accent
                    border.width: 1.5
                    border.color: Theme.bgCard
                    scale:  Svc.Tailscale.running ? 1 : 0
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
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
                    onClicked: {
                        // The password field keeps the menu open, so a click closes it
                        if (root.activeMenu === "network" && networkMenu.activeNetworkItem) {
                            root.activeMenu = ""
                            return
                        }
                        root.activeMenu = "network"
                        networkMenu.cancelClose()
                    }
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
