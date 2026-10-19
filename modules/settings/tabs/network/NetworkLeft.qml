import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Services

ColumnLayout {
    required property var rootTab

    spacing: 25
    Layout.alignment: Qt.AlignTop

    property var savedNetworks: Array.from(Services.Network.networks).filter(n => Services.Network.hasSavedProfile(n.ssid))
    property var availableNetworks: Array.from(Services.Network.networks).filter(n => !Services.Network.hasSavedProfile(n.ssid))

    function getWifiIcon(strength) {
        if (strength >= 80) return "󰤨"
        if (strength >= 60) return "󰤥"
        if (strength >= 40) return "󰤢"
        if (strength >= 20) return "󰤟"
        return "󰤯"
    }

    // --- Header: Adapter Info & Controls ---
    RowLayout {
        Layout.fillWidth: true
        spacing: 15

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                text: "Wi-Fi"
                color: Theme.fgMain
                font.family: Theme.textFont
                font.pixelSize: 28
                font.bold: true
            }

            Text {
                Layout.fillWidth: true
                text: Services.Network.hotspotActive ? `Hotspot active · ${Services.Network.hotspotSsid}`
                    : (Services.Network.wifiEnabled ? "Scanning for networks..." : "Wi-Fi is disabled")
                color: Theme.fgMuted
                font.family: Theme.textFont
                font.pixelSize: 14
            }
        }

        Rectangle {
            width: 40; height: 40; radius: 8
            color: scanMouse.containsMouse ? Theme.bgItemHover : "transparent"
            visible: Services.Network.wifiEnabled
            
            Text {
                anchors.centerIn: parent
                text: "󰑖"
                font.family: Theme.iconFont
                font.pixelSize: 20
                color: Services.Network.scanning ? Theme.accent : Theme.fgMain
                RotationAnimation on rotation {
                    loops: Animation.Infinite
                    from: 0; to: 360; duration: 1000
                    running: Services.Network.scanning
                }
            }
            MouseArea {
                id: scanMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Services.Network.rescanWifi()
            }
        }

        Rectangle {
            width: 50; height: 26; radius: 13
            color: Services.Network.wifiEnabled ? Theme.accent : Theme.bgItem
            
            Rectangle {
                width: 22; height: 22; radius: 11
                y: 2
                x: Services.Network.wifiEnabled ? parent.width - width - 2 : 2
                color: Theme.bgCard
                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
            }
            
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Services.Network.toggleWifi()
            }
        }
    }

    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.outline }

    // --- Network Lists Container ---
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
                visible: savedNetworks.length > 0 && Services.Network.wifiEnabled

                Text {
                    text: "Known Networks"
                    color: Theme.fgMain
                    font.family: Theme.textFont
                    font.pixelSize: 18
                    font.bold: true
                }

                Repeater {
                    model: savedNetworks
                    delegate: networkDelegateComponent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10
                visible: availableNetworks.length > 0 && Services.Network.wifiEnabled

                Text {
                    text: "Available Networks"
                    color: Theme.fgMain
                    font.family: Theme.textFont
                    font.pixelSize: 18
                    font.bold: true
                }

                Repeater {
                    model: availableNetworks
                    delegate: networkDelegateComponent
                }
            }
        }
    }

    // --- Hotspot: Connected Devices ---
    ColumnLayout {
        Layout.fillWidth: true
        Layout.rightMargin: 10
        spacing: 10
        visible: Services.Network.hotspotActive

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.outline }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: "Connected Devices"
                color: Theme.fgMain
                font.family: Theme.textFont
                font.pixelSize: 18
                font.bold: true
                Layout.fillWidth: true
            }

            Text {
                text: Services.Network.hotspotClients.length
                color: Theme.accent
                font.family: Theme.textFont
                font.pixelSize: 18
                font.bold: true
            }
        }

        Text {
            visible: Services.Network.hotspotClients.length === 0
            text: "No devices connected"
            color: Theme.fgMuted
            font.family: Theme.textFont
            font.pixelSize: 13
        }

        Repeater {
            model: Services.Network.hotspotClients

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
                            text: `${modelData.ip || modelData.mac} · ${Services.Network.formatDuration(modelData.connectedTime)} · ${modelData.signal} dBm`
                            color: Theme.fgMuted
                            font.family: Theme.textFont
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }

                    // From the AP's view: tx = sent to the device (its download), rx = its upload
                    Text {
                        text: `↓ ${Services.Network.formatBytes(modelData.txBytes)} · ${Services.Network.formatBytes(modelData.txRate)}/s`
                            + `\n↑ ${Services.Network.formatBytes(modelData.rxBytes)} · ${Services.Network.formatBytes(modelData.rxRate)}/s`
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
            
            readonly property bool isSelected: rootTab.activeNetwork && rootTab.activeNetwork.ssid === modelData.ssid
            readonly property bool isConnecting: Services.Network.pendingConnection !== null && Services.Network.pendingConnection.ssid === modelData.ssid
            
            color: isSelected ? Theme.bgItem : (netMouse.containsMouse ? Theme.bgItemHover : "transparent")
            border.width: isSelected ? 1 : 0
            border.color: Theme.outline

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15
                anchors.rightMargin: 15
                spacing: 15

                Text {
                    text: getWifiIcon(modelData.strength)
                    color: modelData.active ? Theme.accent : Theme.fgMuted
                    font.family: Theme.iconFont
                    font.pixelSize: 24
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    
                    Text {
                        Layout.fillWidth: true
                        text: modelData.ssid !== "" ? modelData.ssid : "Hidden Network"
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
                            if (modelData.active) return "Connected"
                            if (Services.Network.hasSavedProfile(modelData.ssid)) return "Saved"
                            return modelData.security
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
                    visible: modelData.isSecure && !Services.Network.hasSavedProfile(modelData.ssid) && !isConnecting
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
