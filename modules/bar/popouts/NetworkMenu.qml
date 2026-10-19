import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import ".."
import "../../../theme.js" as Theme
import "../../../utils"
import "../../../services"

BarDropdownMenu {
    id: root

    required property var barPalette

    signal requestSettingsOpen()
    menuBgColor: barPalette.bg

    property var activeNetworkItem: null

    canClose: !activeNetworkItem

    onTriggerItemChanged: {
        if (triggerItem) {
            cancelClose()
            refreshNetworks()
        }
    }

    function refreshNetworks() {
        Network.getWifiStatus()
        Nmcli.rescanWifi(false)
        Nmcli.getNetworks(() => Network.syncNetworksFromNmcli())
    }

    // ── Wired / Ethernet ──────────────────────────────────────────────────────
    ColumnLayout {
        // Show block only if Ethernet is physically connected
        visible: Network.activeEthernet !== null && Network.activeEthernet.connected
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
                    // Extract connection profile name retrieved by Nmcli or fallback to "Ethernet"
                    text: Network.activeEthernet ? (Network.activeEthernet.connection || "Ethernet") : "Ethernet"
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
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.topMargin: 4
            Layout.bottomMargin: 4
            color: Theme.border
        }
    }

    // ── Header ────────────────────────────────────────────────────────────────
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

    // ── Enabled toggle + Rescan (side by side) ────────────────────────────────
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
            visible: Network.wifiEnabled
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
                    running: Network.scanning
                }
            }

            MouseArea {
                id: rescanSmallMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.cancelClose()
                    Network.getWifiStatus()
                    Nmcli.rescanWifi(true)
                }
            }
        }

        // Enabled toggle
        Rectangle {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 20
            radius: 10
            color: Network.wifiEnabled ? Theme.accent : Theme.bgItem

            Rectangle {
                width: 16; height: 16; radius: 8; y: 2
                x: Network.wifiEnabled ? parent.width - width - 2 : 2
                color: Network.wifiEnabled ? Theme.textOnAccent : Theme.fgMuted
                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Network.toggleWifi()
            }
        }
    }

    // ── Hotspot toggle ────────────────────────────────────────────────────────
    RowLayout {
        visible: Network.hotspotAvailable
        Layout.fillWidth: true
        Layout.preferredHeight: 30
        spacing: 8

        Text {
            text: "󰀂"
            color: Network.hotspotActive ? Theme.accent : Theme.fgMain
            font.family: Theme.iconFont
            font.pixelSize: 15
            Layout.leftMargin: 2
        }

        Text {
            text: Network.hotspotActive ? qsTr("Hotspot · %1").arg(Network.hotspotSsid) : qsTr("Hotspot")
            color: Network.hotspotActive ? Theme.accent : Theme.fgMain
            font.family: Theme.textFont
            font.pixelSize: 13
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        // Connected devices count
        Rectangle {
            visible: Network.hotspotActive && !Network.hotspotBusy
            Layout.preferredWidth: Math.max(20, clientCountText.implicitWidth + 10)
            Layout.preferredHeight: 20
            radius: 10
            color: Network.hotspotClients.length > 0 ? Theme.accent : Theme.bgItem

            Text {
                id: clientCountText
                anchors.centerIn: parent
                text: Network.hotspotClients.length
                color: Network.hotspotClients.length > 0 ? Theme.textOnAccent : Theme.fgMuted
                font.family: Theme.textFont
                font.pixelSize: 12
                font.bold: true
            }
        }

        BusyIndicator {
            visible: Network.hotspotBusy
            running: Network.hotspotBusy
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
        }

        Rectangle {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 20
            radius: 10
            color: Network.hotspotActive ? Theme.accent : Theme.bgItem
            opacity: Network.hotspotBusy ? 0.6 : 1.0

            Rectangle {
                width: 16; height: 16; radius: 8; y: 2
                x: Network.hotspotActive ? parent.width - width - 2 : 2
                color: Network.hotspotActive ? Theme.textOnAccent : Theme.fgMuted
                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                enabled: !Network.hotspotBusy
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.cancelClose()
                    Network.toggleHotspot()
                }
            }
        }
    }

    // ── Network count ─────────────────────────────────────────────────────────
    Text {
        visible: Network.wifiEnabled && !Network.hotspotActive
        text: Network.networks.length === 1
            ? qsTr("1 network available")
            : qsTr("%1 networks available").arg(Network.networks.length)
        color: Theme.fgMuted
        font.family: Theme.textFont
        font.pixelSize: 12
        Layout.fillWidth: true
        Layout.leftMargin: 2
        Layout.topMargin: 2
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.topMargin: 4
        color: Theme.border
    }

    // ── Saved Networks ────────────────────────────────────────────────────────
    Repeater {
        model: {
            if (!Network.wifiEnabled || Network.hotspotActive) return [];
            var res = [];
            for (var i = 0; i < Network.networks.length; i++) {
                if (Network.hasSavedProfile(Network.networks[i].ssid)) {
                    res.push(Network.networks[i]);
                }
            }
            return res;
        }
        delegate: networkDelegateComp
    }

    // ── Dynamic Separator ─────────────────────────────────────────────────────
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        color: Theme.border
        // Show only if both saved and unsaved networks exist simultaneously
        visible: {
            if (!Network.wifiEnabled || Network.hotspotActive) return false;
            var hasSaved = false;
            var hasUnsaved = false;
            for (var i = 0; i < Network.networks.length; i++) {
                if (Network.hasSavedProfile(Network.networks[i].ssid)) hasSaved = true;
                else hasUnsaved = true;
            }
            return hasSaved && hasUnsaved;
        }
    }

    // ── Other Networks ────────────────────────────────────────────────────────
    Repeater {
        model: {
            if (!Network.wifiEnabled || Network.hotspotActive) return [];
            var res = [];
            for (var i = 0; i < Network.networks.length; i++) {
                if (!Network.hasSavedProfile(Network.networks[i].ssid)) {
                    res.push(Network.networks[i]);
                }
            }
            return res;
        }
        delegate: networkDelegateComp
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.topMargin: 4
        color: Theme.border
    }

    // ── Open Settings ─────────────────────────────────────────────────────────
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 36
        radius: 18
        color: openSettingsMouse.containsMouse ? Theme.accent : Theme.bgItem

        RowLayout {
            anchors.centerIn: parent
            spacing: 8

            Text {
                text: "󰒓"
                color: openSettingsMouse.containsMouse ? Theme.textOnAccent : Theme.fgMain
                font.family: Theme.iconFont
                font.pixelSize: 15
            }

            Text {
                text: qsTr("Open settings")
                color: openSettingsMouse.containsMouse ? Theme.textOnAccent : Theme.fgMain
                font.family: Theme.textFont
                font.pixelSize: 13
            }
        }

        MouseArea {
            id: openSettingsMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.cancelClose()
                root.requestSettingsOpen()
            }
        }
    }

    // ── Single Network Delegate (Component) ───────────────────────────────────
    Component {
        id: networkDelegateComp

        Rectangle {
            id: networkDelegate

            required property var modelData
            property var network: modelData
            property bool requiresPassword: false
            property bool isConnecting: Nmcli.connectingSsid() === network.ssid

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
                        text: network.strength > 75 ? "󰤨" : (network.strength > 50 ? "󰤥" : "󰤢")
                        color: network.active ? Theme.accent : Theme.fgMain
                        font.family: Theme.iconFont
                        font.pixelSize: 16
                    }

                    Text {
                        visible: network.isSecure
                        text: ""
                        color: network.active ? Theme.accent : Theme.fgMuted
                        font.family: Theme.iconFont
                        font.pixelSize: 13
                    }

                    Text {
                        text: network.ssid
                        color: network.active ? Theme.accent : Theme.fgMain
                        font.family: Theme.textFont
                        font.pixelSize: 13
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        Layout.preferredWidth: 26
                        Layout.preferredHeight: 26
                        radius: 13
                        color: network.active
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
                            text: network.active ? "󰌺" : "󰌹"
                            color: network.active ? Theme.textOnAccent : Theme.fgMuted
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
                                NetworkConnection.connectWithPassword(network, passwordInput.text, null)
                                networkDelegate.requiresPassword = false
                                root.activeNetworkItem = null
                            }
                        }
                    }
                }
            }

            function toggleConnection() {
                root.cancelClose()
                if (network.active) {
                    Network.disconnectFromNetwork()
                } else {
                    NetworkConnection.handleConnect(network, () => {
                        networkDelegate.requiresPassword = true
                        root.activeNetworkItem = networkDelegate
                        passwordInput.forceActiveFocus()
                    })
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
