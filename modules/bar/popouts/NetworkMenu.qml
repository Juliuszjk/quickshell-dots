import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import ".."
import "../../../theme.js" as Theme
import "../../../components/controls"
import "../../../services" as Svc
import "../../../components/widgets"

// NetworkMenu — bar dropdown: Wi-Fi power, Ethernet, hotspot, saved and other
// networks with an inline password field, link to Settings; the header shows
// whether Tailscale is up and how many of your devices are online.

BarDropdownMenu {
    id: root


    signal requestSettingsOpen()

    property var activeNetworkItem: null

    canClose:      !activeNetworkItem
    wantsKeyboard: !!activeNetworkItem

    function cancelPassword() {
        if (!activeNetworkItem) return
        activeNetworkItem.requiresPassword = false
        activeNetworkItem = null
    }

    // Keep NetworkManager scanning while the menu is open
    onTriggerItemChanged: {
        if (triggerItem) {
            cancelClose()
            Svc.Network.holdScan(root)
            Svc.Tailscale.refreshPeers()
        } else {
            Svc.Network.releaseScan(root)
            cancelPassword()
        }
    }

    readonly property bool listVisible: Svc.Network.wifiEnabled && !Svc.Network.hotspotActive
    readonly property var  savedNetworks: listVisible ? Svc.Network.networks.filter(n => n.known) : []
    readonly property var  otherNetworks: listVisible ? Svc.Network.networks.filter(n => !n.known) : []

    // ── WIRED / ETHERNET ──────────────────────────────────────────────────────
    ColumnLayout {
        // Show block only if Ethernet is physically connected
        visible: Svc.Network.hasEthernet
        Layout.fillWidth: true
        spacing: 4

        Text {
            text: qsTr("Wired")
            color: Theme.fgMain
            font.family: Theme.textFont
            font.pixelSize: 15
            font.bold: true
            Layout.fillWidth: true
            Layout.topMargin: 2
            Layout.leftMargin: 2
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            color: Theme.bgItem
            radius: 6

            RowLayout {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 8

                Text {
                    text: "󰈀"
                    color: Theme.accent
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                }

                Text {
                    text: Svc.Network.ethernetName
                    color: Theme.accent
                    font.family: Theme.textFont
                    font.pixelSize: 13
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Text {
                    text: "󰌺"
                    color: Theme.accent
                    font.family: Theme.iconFont
                    font.pixelSize: 14
                }
            }
        }

        // Distinct visual separation below the Ethernet tile
        Separator {
            Layout.topMargin: 4
            Layout.bottomMargin: 4
        }
    }

    // ── HEADER (+ Tailscale status; switching it needs sudo, so not here) ─────
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 2
        Layout.leftMargin: 2
        spacing: 6

        Text {
            text: qsTr("Wireless")
            color: Theme.fgMain
            font.family: Theme.textFont
            font.pixelSize: 15
            font.bold: true
            Layout.fillWidth: true
        }

        Text {
            visible: Svc.Tailscale.running
            text: Svc.Tailscale.icon
            color: Theme.accent
            font.family: Theme.iconFont
            font.pixelSize: 13
        }
        Text {
            visible: Svc.Tailscale.running
            text: Svc.Tailscale.total > 0 ? qsTr("Tailscale · %1/%2 online").arg(Svc.Tailscale.online).arg(Svc.Tailscale.total)
                                          : qsTr("Tailscale")
            color: Theme.accent
            font.family: Theme.textFont
            font.pixelSize: 12
            font.weight: 600
        }
    }

    // ── ENABLED TOGGLE + RESCAN (side by side) ────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 30
        spacing: 6

        Text {
            text: qsTr("Enabled")
            color: Theme.fgMain
            font.family: Theme.textFont
            font.pixelSize: 13
            Layout.fillWidth: true
            Layout.leftMargin: 2
        }

        // Rescan button
        Rectangle {
            visible: Svc.Network.wifiEnabled
            width: 28
            height: 20
            radius: 6
            color: rescanSmallMouse.containsMouse ? Theme.accent : Theme.bgItem

            Text {
                anchors.centerIn: parent
                text: "󰑐"
                color: rescanSmallMouse.containsMouse ? Theme.textOnAccent : Theme.fgMain
                font.family: Theme.iconFont
                font.pixelSize: 13

                RotationAnimation on rotation {
                    loops: Animation.Infinite
                    from: 0; to: 360; duration: 900
                    running: Svc.Network.scanning
                }
            }

            MouseArea {
                id: rescanSmallMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.cancelClose()
                    Svc.Network.rescanWifi()
                }
            }
        }

        Toggle {
            compact: true
            checked: Svc.Network.wifiEnabled
            onToggled: Svc.Network.toggleWifi()
        }
    }

    // ── HOTSPOT TOGGLE ────────────────────────────────────────────────────────
    RowLayout {
        visible: Svc.Network.hotspotAvailable
        Layout.fillWidth: true
        Layout.preferredHeight: 30
        spacing: 8

        Text {
            text: "󰀂"
            color: Svc.Network.hotspotActive ? Theme.accent : Theme.fgMain
            font.family: Theme.iconFont
            font.pixelSize: 15
            Layout.leftMargin: 2
        }

        Text {
            text: Svc.Network.hotspotActive ? qsTr("Hotspot · %1").arg(Svc.Network.hotspotSsid) : qsTr("Hotspot")
            color: Svc.Network.hotspotActive ? Theme.accent : Theme.fgMain
            font.family: Theme.textFont
            font.pixelSize: 13
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        // Connected devices count
        Rectangle {
            visible: Svc.Network.hotspotActive && !Svc.Network.hotspotBusy
            Layout.preferredWidth: Math.max(20, clientCountText.implicitWidth + 10)
            Layout.preferredHeight: 20
            radius: 10
            color: Svc.Network.hotspotClients.length > 0 ? Theme.accent : Theme.bgItem

            Text {
                id: clientCountText
                anchors.centerIn: parent
                text: Svc.Network.hotspotClients.length
                color: Svc.Network.hotspotClients.length > 0 ? Theme.textOnAccent : Theme.fgMuted
                font.family: Theme.textFont
                font.pixelSize: 12
                font.bold: true
            }
        }

        BusyIndicator {
            visible: Svc.Network.hotspotBusy
            running: Svc.Network.hotspotBusy
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
        }

        Toggle {
            compact: true
            enabled: !Svc.Network.hotspotBusy
            checked: Svc.Network.hotspotActive
            onToggled: {
                root.cancelClose()
                Svc.Network.toggleHotspot()
            }
        }
    }

    // ── NETWORK COUNT ─────────────────────────────────────────────────────────
    Text {
        visible: Svc.Network.wifiEnabled && !Svc.Network.hotspotActive
        text: Svc.Network.networks.length === 1
            ? qsTr("1 network available")
            : qsTr("%1 networks available").arg(Svc.Network.networks.length)
        color: Theme.fgMuted
        font.family: Theme.textFont
        font.pixelSize: 12
        Layout.fillWidth: true
        Layout.leftMargin: 2
        Layout.topMargin: 2
    }

    Separator {
        Layout.topMargin: 4
    }

    // ── SAVED NETWORKS ────────────────────────────────────────────────────────
    // ScriptModel keeps delegates (and a half-typed password) while signal levels change
    Repeater {
        model: ScriptModel { values: root.savedNetworks }
        delegate: NetworkMenuItem { menu: root }
    }

    // ── DYNAMIC SEPARATOR ─────────────────────────────────────────────────────
    Separator {
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        // Show only if both saved and unsaved networks exist simultaneously
        visible: root.savedNetworks.length > 0 && root.otherNetworks.length > 0
    }

    // ── OTHER NETWORKS ────────────────────────────────────────────────────────
    Repeater {
        model: ScriptModel { values: root.otherNetworks }
        delegate: NetworkMenuItem { menu: root }
    }

    Separator {
        Layout.topMargin: 4
    }

    // ── OPEN SETTINGS ─────────────────────────────────────────────────────────
    PillButton {
        icon:  "󰒓"
        label: qsTr("Open settings")
        onClicked: {
            root.cancelClose()
            root.requestSettingsOpen()
        }
    }
}
