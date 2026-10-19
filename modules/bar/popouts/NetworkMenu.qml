import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import ".."
import "../../../theme.js" as Theme
import "../../../components/controls"
import "../../../utils"
import "../../../services" as Svc
import "../../../components/widgets"

// NetworkMenu — bar dropdown: Wi-Fi power, Ethernet, hotspot, saved and other
// networks with an inline password field, link to Settings.

BarDropdownMenu {
    id: root

    required property var barPalette

    signal requestSettingsOpen()
    menuBgColor: barPalette.bg

    property var activeNetworkItem: null

    canClose: !activeNetworkItem

    // Keep NetworkManager scanning while the menu is open
    onTriggerItemChanged: {
        if (triggerItem) {
            cancelClose()
            Svc.Network.holdScan(root)
        } else {
            Svc.Network.releaseScan(root)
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

    // ── HEADER ────────────────────────────────────────────────────────────────
    Text {
        text: qsTr("Wireless")
        color: Theme.fgMain
        font.family: Theme.textFont
        font.pixelSize: 15
        font.bold: true
        Layout.fillWidth: true
        Layout.topMargin: 2
        Layout.leftMargin: 2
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
        delegate: networkDelegateComp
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
        delegate: networkDelegateComp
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

    // ── SINGLE NETWORK DELEGATE (Component) ───────────────────────────────────
    Component {
        id: networkDelegateComp

        Rectangle {
            id: networkDelegate

            required property var modelData
            property var network: modelData
            property bool requiresPassword: false
            readonly property bool isConnecting: Svc.Network.isConnecting(network)
            readonly property int  strength:     Svc.Network.strengthOf(network)

            Layout.fillWidth: true
            Layout.preferredHeight: requiresPassword ? 80 : 36
            color: networkMouse.containsMouse || requiresPassword ? Theme.bgItemHover : "transparent"
            radius: 6

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: networkDelegate.strength > 75 ? "󰤨" : (networkDelegate.strength > 50 ? "󰤥" : "󰤢")
                        color: network.connected ? Theme.accent : Theme.fgMain
                        font.family: Theme.iconFont
                        font.pixelSize: 16
                    }

                    Text {
                        visible: Svc.Network.isSecure(network)
                        text: ""
                        color: network.connected ? Theme.accent : Theme.fgMuted
                        font.family: Theme.iconFont
                        font.pixelSize: 13
                    }

                    Text {
                        text: network.name
                        color: network.connected ? Theme.accent : Theme.fgMain
                        font.family: Theme.textFont
                        font.pixelSize: 13
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        Layout.preferredWidth: 26
                        Layout.preferredHeight: 26
                        radius: 13
                        color: network.connected
                            ? (linkMouse.containsMouse ? Theme.bgItem : Theme.accent)
                            : (linkMouse.containsMouse ? Theme.bgItemHover : "transparent")

                        BusyIndicator {
                            anchors.fill: parent; anchors.margins: 4
                            running: networkDelegate.isConnecting
                            visible: networkDelegate.isConnecting
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !networkDelegate.isConnecting
                            text: network.connected ? "󰌺" : "󰌹"
                            color: network.connected ? Theme.textOnAccent : Theme.fgMuted
                            font.family: Theme.iconFont
                            font.pixelSize: 14
                        }

                        MouseArea {
                            id: linkMouse
                            anchors.fill: parent
                            hoverEnabled: !networkDelegate.isConnecting
                            enabled: !networkDelegate.isConnecting
                            cursorShape: Qt.PointingHandCursor
                            onClicked: networkDelegate.toggleConnection()
                        }
                    }
                }

                RowLayout {
                    visible: networkDelegate.requiresPassword
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28
                        color: Theme.bgItem
                        radius: 4
                        border.color: Theme.border

                        TextInput {
                            id: passwordInput
                            anchors.fill: parent; anchors.margins: 6
                            color: Theme.fgMain
                            font.family: Theme.textFont
                            font.pixelSize: 12
                            echoMode: TextInput.Password
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            onAccepted: connectMouse.clicked(null)
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 28
                        color: Theme.accent
                        radius: 4

                        Text {
                            anchors.centerIn: parent
                            text: "󰒄"
                            color: Theme.textOnAccent
                            font.family: Theme.iconFont
                            font.pixelSize: 14
                        }

                        MouseArea {
                            id: connectMouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Svc.Network.connectWithPassword(network, passwordInput.text)
                                networkDelegate.requiresPassword = false
                                root.activeNetworkItem = null
                            }
                        }
                    }
                }
            }

            // Saved or open networks connect directly; a new WPA network asks for
            // its password here; a new enterprise one (EAP) needs Settings → Advanced
            function toggleConnection() {
                root.cancelClose()
                if (network.connected) {
                    Svc.Network.disconnect(network)
                } else if (network.known || !Svc.Network.isSecure(network)) {
                    Svc.Network.connect(network)
                } else if (Svc.Network.isEnterprise(network)) {
                    root.requestSettingsOpen()
                } else {
                    networkDelegate.requiresPassword = true
                    root.activeNetworkItem = networkDelegate
                    passwordInput.forceActiveFocus()
                }
            }

            MouseArea {
                id: networkMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: !networkDelegate.requiresPassword
                cursorShape: Qt.PointingHandCursor
                z: -1
                onClicked: networkDelegate.toggleConnection()
            }
        }
    }
}
