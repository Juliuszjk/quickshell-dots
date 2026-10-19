import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../components/widgets"
import "../../../../services" as Svc

// BluetoothRight — details of the selected Bluetooth device: status, connect /
// disconnect, rename, forget.

Item {
    id: rightPanelRoot
    required property var btContext
    required property var rootTab

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredWidth: 40

    property bool isEditingDevice: false
    property bool isMobile: false

    // ── BACK BUTTON ───────────────────────────────────────────────────────────
    // Mobile only
    Rectangle {
        z: 10
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 15
        anchors.leftMargin: 15
        width: 40; height: 40; radius: 8
        color: backMouse.containsMouse ? Theme.bgItemHover : "transparent"
        visible: isMobile && rootTab.activeDevice !== null

        Text {
            anchors.centerIn: parent
            text: "󰁍" // Arrow left
            font.family: Theme.iconFont
            font.pixelSize: 22
            color: Theme.fgMain
        }
        MouseArea {
            id: backMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                isEditingDevice = false
                rootTab.clearSelection()
            }
        }
    }

    // ── ACTIVE DEVICE DETAILS ─────────────────────────────────────────────────
    ColumnLayout {
        id: activeStateLayout
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 25
        visible: rootTab.activeDevice !== null

        Connections {
            target: rootTab
            function onActiveDeviceChanged() {
                isEditingDevice = false
            }
        }

        Item { Layout.preferredHeight: 10 }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 100; height: 100; radius: 50
            color: Theme.bgItem
            
            Text {
                anchors.centerIn: parent
                text: rootTab.activeDevice ? Svc.BluetoothService.typeIcon(rootTab.activeDevice.icon) : "󰂯"
                font.family: Theme.iconFont
                font.pixelSize: 48
                color: Theme.accent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                visible: !isEditingDevice
                Layout.fillWidth: true
                text: rootTab.activeDevice ? (rootTab.activeDevice.name !== "" ? rootTab.activeDevice.name : "Unknown Device") : ""
                color: Theme.fgMain
                font.family: Theme.textFont
                font.pixelSize: 22
                font.bold: true
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }

            TextField {
                id: deviceNameInput
                visible: isEditingDevice
                Layout.fillWidth: true
                text: rootTab.activeDevice ? rootTab.activeDevice.name : ""
                font.family: Theme.textFont
                font.pixelSize: 16
                color: Theme.fgMain
                padding: 10
                verticalAlignment: TextInput.AlignVCenter
                background: Rectangle {
                    color: Theme.bgItem
                    radius: 6
                    border.width: 1
                    border.color: Theme.outline
                }
                onAccepted: {
                    btContext.renameDevice(rootTab.activeDevice, text)
                    isEditingDevice = false
                }
            }
            
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: rootTab.activeDevice ? (rootTab.activeDevice.connected ? "Connected" : "Disconnected") : ""
                color: (rootTab.activeDevice && rootTab.activeDevice.connected) ? Theme.accent : Theme.fgMuted
                font.family: Theme.textFont
                font.pixelSize: 14
            }
        }

        Separator {
 
            Layout.topMargin: 10 
            Layout.bottomMargin: 10 
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            // CONNECT BUTTON
            Rectangle {
                Layout.fillWidth: true
                height: 45; radius: 8
                color: rootTab.activeDevice && rootTab.activeDevice.connected ? Theme.bgItem : Theme.accent
                
                Text {
                    anchors.centerIn: parent
                    text: rootTab.activeDevice && rootTab.activeDevice.connected ? "Disconnect" : "Connect"
                    color: rootTab.activeDevice && rootTab.activeDevice.connected ? Theme.fgMain : Theme.fgOnAccent
                    font.family: Theme.textFont
                    font.pixelSize: 16
                    font.bold: true
                    elide: Text.ElideRight
                }
                
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if(rootTab.activeDevice) btContext.toggleDeviceConnection(rootTab.activeDevice)
                }
            }

            // RENAME BUTTON
            Rectangle {
                Layout.fillWidth: true
                height: 45; radius: 8
                color: isEditingDevice ? Theme.accent : (renameDeviceMouse.containsMouse ? Theme.bgItemHover : "transparent")
                border.width: 1
                border.color: Theme.outline
                
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 15
                    anchors.rightMargin: 15
                    spacing: 12
                    
                    Text { 
                        text: isEditingDevice ? "󰄬" : "󰑈"
                        color: isEditingDevice ? Theme.fgOnAccent : Theme.fgMain
                        font.family: Theme.iconFont; font.pixelSize: 18 
                        Layout.alignment: Qt.AlignVCenter
                    }
                    Text { 
                        text: isEditingDevice ? "Save New Alias" : "Rename Device"
                        color: isEditingDevice ? Theme.fgOnAccent : Theme.fgMain 
                        font.family: Theme.textFont
                        font.pixelSize: 16
                        Layout.fillWidth: true 
                        Layout.alignment: Qt.AlignVCenter
                        elide: Text.ElideRight
                    }
                }
                
                MouseArea {
                    id: renameDeviceMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (isEditingDevice) {
                            btContext.renameDevice(rootTab.activeDevice, deviceNameInput.text)
                            isEditingDevice = false
                        } else {
                            deviceNameInput.text = rootTab.activeDevice.name
                            isEditingDevice = true
                            deviceNameInput.forceActiveFocus()
                        }
                    }
                }
            }

            // TRUST BUTTON
            Rectangle {
                Layout.fillWidth: true
                height: 45; radius: 8
                color: rootTab.activeDevice && rootTab.activeDevice.trusted ? Theme.bgItem : (trustMouse.containsMouse ? Theme.bgItemHover : "transparent")
                border.width: 1
                border.color: rootTab.activeDevice && rootTab.activeDevice.trusted ? Theme.accent : Theme.outline
                
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 15
                    anchors.rightMargin: 15
                    spacing: 12
                    
                    Text { 
                        text: rootTab.activeDevice && rootTab.activeDevice.trusted ? "󰛡" : "󰛠"
                        color: rootTab.activeDevice && rootTab.activeDevice.trusted ? Theme.accent : Theme.fgMain
                        font.family: Theme.iconFont; font.pixelSize: 18 
                        Layout.alignment: Qt.AlignVCenter
                    }
                    Text { 
                        text: rootTab.activeDevice && rootTab.activeDevice.trusted ? "Trusted Device (Active)" : "Trust Device"
                        color: Theme.fgMain
                        font.family: Theme.textFont; font.pixelSize: 16
                        Layout.fillWidth: true 
                        Layout.alignment: Qt.AlignVCenter
                        elide: Text.ElideRight
                    }
                }
                
                MouseArea {
                    id: trustMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if(rootTab.activeDevice) btContext.toggleTrust(rootTab.activeDevice)
                }
            }

            // BLOCK BUTTON
            Rectangle {
                Layout.fillWidth: true
                height: 45; radius: 8
                color: rootTab.activeDevice && rootTab.activeDevice.blocked ? Theme.bgItem : (blockMouse.containsMouse ? Theme.bgItemHover : "transparent")
                border.width: 1
                border.color: rootTab.activeDevice && rootTab.activeDevice.blocked ? Theme.accentRed : Theme.outline
                
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 15
                    anchors.rightMargin: 15
                    spacing: 12

                    Text { 
                        text: "󰜺"
                        color: rootTab.activeDevice && rootTab.activeDevice.blocked ? Theme.accentRed : Theme.fgMain
                        font.family: Theme.iconFont; font.pixelSize: 18 
                        Layout.alignment: Qt.AlignVCenter
                    }
                    Text { 
                        text: rootTab.activeDevice && rootTab.activeDevice.blocked ? "Blocked Device (Isolated)" : "Block Device"
                        color: Theme.fgMain
                        font.family: Theme.textFont; font.pixelSize: 16
                        Layout.fillWidth: true 
                        Layout.alignment: Qt.AlignVCenter
                        elide: Text.ElideRight
                    }
                }
                
                MouseArea {
                    id: blockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if(rootTab.activeDevice) btContext.toggleBlock(rootTab.activeDevice)
                }
            }

            // FORGET BUTTON
            Rectangle {
                Layout.fillWidth: true
                height: 45; radius: 8
                color: removeMouse.containsMouse ? Theme.accentRed : "transparent"
                border.width: 1
                border.color: Theme.accentRed
                Layout.topMargin: 10
                
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 15
                    anchors.rightMargin: 15
                    spacing: 12

                    Text { 
                        text: "󰆴"
                        color: removeMouse.containsMouse ? Theme.bgCard : Theme.accentRed
                        font.family: Theme.iconFont; font.pixelSize: 18 
                        Layout.alignment: Qt.AlignVCenter
                    }
                    Text { 
                        text: "Forget Device"
                        color: removeMouse.containsMouse ? Theme.bgCard : Theme.accentRed
                        font.family: Theme.textFont; font.pixelSize: 16
                        Layout.fillWidth: true 
                        Layout.alignment: Qt.AlignVCenter
                        elide: Text.ElideRight
                    }
                }
                
                MouseArea {
                    id: removeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (rootTab.activeDevice) {
                            btContext.forgetDevice(rootTab.activeDevice)
                            rootTab.activeDevice = null
                        }
                    }
                }
            }
        }
        
        Item { Layout.fillHeight: true }
    }

    // ── EMPTY STATE ───────────────────────────────────────────────────────────
    ColumnLayout {
        id: emptyStateLayout
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        visible: rootTab.activeDevice === null
        spacing: 15
        
        Item { Layout.fillHeight: true }
        
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "󰂯"
            color: Theme.outline
            font.family: Theme.iconFont
            font.pixelSize: 64
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Select a device to view details"
            color: Theme.fgMuted
            font.family: Theme.textFont
            font.pixelSize: 16
        }
        
        Item { Layout.fillHeight: true }
    }
}
