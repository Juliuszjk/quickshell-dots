import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../components/controls"
import "../../../../services" as Svc
import "../../../../components/widgets"

// NetworkLeft — Settings → Network left column: Wi-Fi power, scan, hotspot with
// its connected devices, saved and available networks.

ColumnLayout {
    id: leftRoot
    required property var rootTab

    spacing: 25
    Layout.alignment: Qt.AlignTop

    property var savedNetworks: Svc.Network.networks.filter(n => n.known)
    property var availableNetworks: Svc.Network.networks.filter(n => !n.known)

    // Keep NetworkManager scanning while the tab is shown
    onVisibleChanged: visible ? Svc.Network.holdScan(leftRoot) : Svc.Network.releaseScan(leftRoot)
    Component.onCompleted: if (visible) Svc.Network.holdScan(leftRoot)
    Component.onDestruction: Svc.Network.releaseScan(leftRoot)

    function getWifiIcon(strength) {
        if (strength >= 80) return "󰤨"
        if (strength >= 60) return "󰤥"
        if (strength >= 40) return "󰤢"
        if (strength >= 20) return "󰤟"
        return "󰤯"
    }

    // ── HEADER: ADAPTER INFO & CONTROLS ───────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: 15

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            SectionHeader {
                variant: "page"
                text: "Wi-Fi"
                Layout.fillWidth: true
            }

            Text {
                Layout.fillWidth: true
                text: Svc.Network.hotspotActive ? `Hotspot active · ${Svc.Network.hotspotSsid}`
                    : (Svc.Network.wifiEnabled ? "Scanning for networks..." : "Wi-Fi is disabled")
                color: Theme.fgMuted
                font.family: Theme.textFont
                font.pixelSize: 14
            }
        }

        Rectangle {
            width: 40; height: 40; radius: 8
            color: scanMouse.containsMouse ? Theme.bgItemHover : "transparent"
            visible: Svc.Network.wifiEnabled
            
            Text {
                anchors.centerIn: parent
                text: "󰑖"
                font.family: Theme.iconFont
                font.pixelSize: 20
                color: Svc.Network.scanning ? Theme.accent : Theme.fgMain
                RotationAnimation on rotation {
                    loops: Animation.Infinite
                    from: 0; to: 360; duration: 1000
                    running: Svc.Network.scanning
                }
            }
            MouseArea {
                id: scanMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Svc.Network.rescanWifi()
            }
        }

        Toggle {
            checked: Svc.Network.wifiEnabled
            onToggled: Svc.Network.toggleWifi()
        }
    }

    Separator {}

    // ── NETWORK LISTS CONTAINER ───────────────────────────────────────────────
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: listsContainer.implicitHeight
        clip: true
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 4 }

        ColumnLayout {
            id: listsContainer
            width: parent.width - 10
            spacing: 30

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10
                visible: savedNetworks.length > 0 && Svc.Network.wifiEnabled

                SectionHeader {
                    text: "Known Networks"
                }

                Repeater {
                    model: savedNetworks
                    delegate: networkDelegateComponent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10
                visible: availableNetworks.length > 0 && Svc.Network.wifiEnabled

                SectionHeader {
                    text: "Available Networks"
                }

                Repeater {
                    model: availableNetworks
                    delegate: networkDelegateComponent
                }
            }
        }
    }

    // ── HOTSPOT: CONNECTED DEVICES ────────────────────────────────────────────
    ColumnLayout {
        Layout.fillWidth: true
        Layout.rightMargin: 10
        spacing: 10
        visible: Svc.Network.hotspotActive

        Separator {}

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            SectionHeader {
                text: "Connected Devices"
                Layout.fillWidth: true
            }

            Text {
                text: Svc.Network.hotspotClients.length
                color: Theme.accent
                font.family: Theme.textFont
                font.pixelSize: 18
                font.bold: true
            }
        }

        Text {
            visible: Svc.Network.hotspotClients.length === 0
            text: "No devices connected"
            color: Theme.fgMuted
            font.family: Theme.textFont
            font.pixelSize: 13
        }

        Repeater {
            model: Svc.Network.hotspotClients

            delegate: Rectangle {
                required property var modelData

                Layout.fillWidth: true
                height: 60; radius: 10
                color: clientMouse.containsMouse ? Theme.bgItemHover : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 15
                    anchors.rightMargin: 15
                    spacing: 15

                    Text {
                        // RSSI dBm -> rough 0..100 strength
                        text: getWifiIcon(Math.max(0, Math.min(100, 2 * (modelData.signal + 100))))
                        color: Theme.accent
                        font.family: Theme.iconFont
                        font.pixelSize: 24
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: modelData.hostname !== "" ? modelData.hostname : "Unknown device"
                            color: Theme.fgMain
                            font.family: Theme.textFont
                            font.pixelSize: 16
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: `${modelData.ip || modelData.mac} · ${Svc.Network.formatDuration(modelData.connectedTime)} · ${modelData.signal} dBm`
                            color: Theme.fgMuted
                            font.family: Theme.textFont
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }

                    // From the AP's view: tx = sent to the device (its download), rx = its upload
                    Text {
                        text: `↓ ${Svc.Network.formatBytes(modelData.txBytes)} · ${Svc.Network.formatBytes(modelData.txRate)}/s`
                            + `\n↑ ${Svc.Network.formatBytes(modelData.rxBytes)} · ${Svc.Network.formatBytes(modelData.rxRate)}/s`
                        color: Theme.fgMuted
                        font.family: Theme.textFont
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignRight
                    }
                }

                MouseArea {
                    id: clientMouse
                    anchors.fill: parent
                    hoverEnabled: true
                }

                ToolTip.visible: clientMouse.containsMouse
                ToolTip.delay: 600
                ToolTip.text: `MAC: ${modelData.mac}`
            }
        }
    }

    Component {
        id: networkDelegateComponent
        
        Rectangle {
            Layout.fillWidth: true
            height: 60; radius: 10
            
            readonly property bool isSelected: rootTab.activeNetwork === modelData
            readonly property bool isConnecting: Svc.Network.isConnecting(modelData)
            
            color: isSelected ? Theme.bgItem : (netMouse.containsMouse ? Theme.bgItemHover : "transparent")
            border.width: isSelected ? 1 : 0
            border.color: Theme.outline

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15
                anchors.rightMargin: 15
                spacing: 15

                Text {
                    text: getWifiIcon(Svc.Network.strengthOf(modelData))
                    color: modelData.connected ? Theme.accent : Theme.fgMuted
                    font.family: Theme.iconFont
                    font.pixelSize: 24
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    
                    Text {
                        Layout.fillWidth: true
                        text: modelData.name
                        color: Theme.fgMain
                        font.family: Theme.textFont
                        font.pixelSize: 16
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: {
                            if (isConnecting) return "Connecting..."
                            if (modelData.connected) return "Connected"
                            if (modelData.known) return "Saved"
                            return Svc.Network.securityText(modelData)
                        }
                        color: isConnecting ? Theme.accent : Theme.fgMuted
                        font.family: Theme.textFont
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }

                // Loading Spinner
                Text {
                    visible: isConnecting
                    text: "󰑖"
                    color: Theme.accent
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                    RotationAnimation on rotation {
                        loops: Animation.Infinite
                        from: 0; to: 360; duration: 1000
                        running: isConnecting
                    }
                }

                // Lock Icon
                Text {
                    visible: Svc.Network.isSecure(modelData) && !modelData.known && !isConnecting
                    text: "󰌾"
                    color: Theme.fgMuted
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                }
            }

            MouseArea {
                id: netMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rootTab.activeNetwork = modelData
            }
        }
    }
}
