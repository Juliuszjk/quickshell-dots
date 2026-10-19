import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme

ColumnLayout {
    required property var btContext
    required property var rootTab

    spacing: 25
    Layout.alignment: Qt.AlignTop

    property bool isEditingAdapter: false

    // --- Header: Adapter Info & Controls ---
    RowLayout {
        Layout.fillWidth: true
        spacing: 15

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                visible: !isEditingAdapter
                Layout.fillWidth: true
                text: btContext.adapterName
                color: Theme.fgMain
                font.family: Theme.textFont
                font.pixelSize: 28
                font.bold: true
                elide: Text.ElideRight
            }

            TextField {
                id: adapterNameInput
                visible: isEditingAdapter
                Layout.fillWidth: true
                text: btContext.adapterName
                font.family: Theme.textFont
                font.pixelSize: 18
                color: Theme.fgMain
                background: Rectangle {
                    color: Theme.bgItem
                    radius: 6
                    border.width: 1
                    border.color: Theme.outline
                }
                onAccepted: {
                    btContext.renameAdapter(text)
                    isEditingAdapter = false
                }
            }
            
            Text {
                Layout.fillWidth: true
                text: btContext.isDiscovering ? "Scanning for devices..." : "Visible to other devices"
                color: Theme.fgMuted
                font.family: Theme.textFont
                font.pixelSize: 14
                elide: Text.ElideRight
            }
        }

        Rectangle {
            width: 40; height: 40; radius: 8
            color: renameMouse.containsMouse ? Theme.bgItemHover : "transparent"
            Text {
                anchors.centerIn: parent
                text: isEditingAdapter ? "󰄬" : "󰑈"
                font.family: Theme.iconFont
                font.pixelSize: 20
                color: Theme.fgMain
            }
            MouseArea {
                id: renameMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (isEditingAdapter) {
                        btContext.renameAdapter(adapterNameInput.text)
                        isEditingAdapter = false
                    } else {
                        adapterNameInput.text = btContext.adapterName
                        isEditingAdapter = true
                        adapterNameInput.forceActiveFocus()
                    }
                }
            }
        }

        Rectangle {
            width: 40; height: 40; radius: 8
            color: scanMouse.containsMouse ? Theme.bgItemHover : "transparent"
            Text {
                anchors.centerIn: parent
                text: "󰑖"
                font.family: Theme.iconFont
                font.pixelSize: 20
                color: btContext.isDiscovering ? Theme.accent : Theme.fgMain
                RotationAnimation on rotation {
                    loops: Animation.Infinite
                    from: 0; to: 360; duration: 1000
                    running: btContext.isDiscovering
                }
            }
            MouseArea {
                id: scanMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: btContext.toggleDiscovery()
            }
        }

        Rectangle {
            width: 50; height: 26; radius: 13
            color: btContext.powerOn ? Theme.accent : Theme.bgItem
            
            Rectangle {
                width: 22; height: 22; radius: 11
                y: 2
                x: btContext.powerOn ? parent.width - width - 2 : 2
                color: Theme.bgCard
                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
            }
            
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (!btContext.powerOn) {
                        unblockBtProc.running = true
                    }
                    btContext.togglePower()
                }
            }

            Process {
                id: unblockBtProc
                command: ["rfkill", "unblock", "bluetooth"]
            }
        }
    }

    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.outline }

    // --- Device Container Views ---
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
                visible: btContext.pairedDevices.length > 0

                Text {
                    text: "Saved Devices"
                    color: Theme.fgMain
                    font.family: Theme.textFont
                    font.pixelSize: 18
                    font.bold: true
                }

                Repeater {
                    model: btContext.pairedDevices
                    delegate: deviceDelegateComponent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10
                visible: btContext.availableDevices.length > 0

                Text {
                    text: "Available Devices"
                    color: Theme.fgMain
                    font.family: Theme.textFont
                    font.pixelSize: 18
                    font.bold: true
                }

                Repeater {
                    model: btContext.availableDevices
                    delegate: deviceDelegateComponent
                }
            }
        }
    }

    Component {
        id: deviceDelegateComponent
        
        Rectangle {
            Layout.fillWidth: true
            height: 60; radius: 10
            
            readonly property bool isSelected: rootTab.activeDevice && rootTab.activeDevice.address === modelData.address
            
            color: isSelected ? Theme.bgItem : (devMouse.containsMouse ? Theme.bgItemHover : "transparent")
            border.width: isSelected ? 1 : 0
            border.color: Theme.outline

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15
                anchors.rightMargin: 15
                spacing: 15

                Text {
                    text: btContext.deviceTypeIcon(modelData.icon)
                    color: modelData.connected ? Theme.accent : Theme.fgMuted
                    font.family: Theme.iconFont
                    font.pixelSize: 24
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    
                    Text {
                        Layout.fillWidth: true
                        text: modelData.name !== "" ? modelData.name : "Unknown Device"
                        color: Theme.fgMain
                        font.family: Theme.textFont
                        font.pixelSize: 16
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.connected ? "Connected" : modelData.address
                        color: Theme.fgMuted
                        font.family: Theme.textFont
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }
            }

            MouseArea {
                id: devMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rootTab.activeDevice = modelData
            }
        }
    }
}
