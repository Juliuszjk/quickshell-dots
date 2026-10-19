import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Bluetooth
import "../../../theme.js" as Theme
import "../../../services" as Svc

// BluetoothMenuItem — one device in the bar's BluetoothMenu: type icon, name,
// battery, and connect / disconnect (pair first when needed).

Rectangle {
    id: deviceDelegate

    required property BluetoothDevice modelData
    required property var menu          // the BluetoothMenu (keeps it open on clicks)
    readonly property bool isConnected:  modelData.connected
    readonly property bool isPaired:     modelData.paired || modelData.bonded
    readonly property bool isConnecting: modelData.state === BluetoothDeviceState.Connecting
                                      || modelData.state === BluetoothDeviceState.Disconnecting

    Layout.fillWidth: true
    Layout.preferredHeight: 36
    color: deviceMouse.containsMouse ? Theme.bgItemHover : "transparent"
    radius: 6

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 4
        spacing: 8

        Text {
            text: Svc.BluetoothService.typeIcon(deviceDelegate.modelData.icon)
            color: deviceDelegate.isConnected ? Theme.accent : Theme.fgMain
            font.family: Theme.iconFont
            font.pixelSize: 16
        }

        Text {
            text: deviceDelegate.modelData.name
            color: deviceDelegate.isConnected ? Theme.accent : Theme.fgMain
            font.family: Theme.textFont
            font.pixelSize: 13
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        Text {
            visible: deviceDelegate.modelData.batteryAvailable && deviceDelegate.isConnected
            text: Svc.BluetoothService.batteryIcon(deviceDelegate.modelData.battery)
            color: deviceDelegate.isConnected ? Theme.accent : Theme.fgMuted
            font.family: Theme.iconFont
            font.pixelSize: 15
        }

        Rectangle {
            Layout.preferredWidth: 26
            Layout.preferredHeight: 26
            radius: 13
            color: deviceDelegate.isConnected
                ? (linkMouse.containsMouse ? Theme.bgItem : Theme.accent)
                : (linkMouse.containsMouse ? Theme.bgItemHover : "transparent")

            BusyIndicator {
                anchors.fill: parent; anchors.margins: 4
                running: deviceDelegate.isConnecting
                visible: deviceDelegate.isConnecting
            }

            Text {
                anchors.centerIn: parent
                visible: !deviceDelegate.isConnecting
                text: deviceDelegate.isConnected ? "󰌺" : "󰌹"
                color: deviceDelegate.isConnected ? Theme.textOnAccent : Theme.fgMuted
                font.family: Theme.iconFont
                font.pixelSize: 14
            }

            MouseArea {
                id: linkMouse
                anchors.fill: parent
                hoverEnabled: !deviceDelegate.isConnecting
                enabled: !deviceDelegate.isConnecting
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    deviceDelegate.menu.cancelClose()
                    const dev = deviceDelegate.modelData
                    if (dev.connected) dev.disconnect()
                    else dev.connect()
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 26
            Layout.preferredHeight: 26
            radius: 13
            visible: deviceDelegate.isPaired && !deviceDelegate.isConnected && !deviceDelegate.isConnecting
            color: trashMouse.containsMouse ? Theme.bgItemHover : "transparent"

            Text {
                anchors.centerIn: parent
                text: "󰩺"
                color: trashMouse.containsMouse ? Theme.accentRed : Theme.fgMuted
                font.family: Theme.iconFont
                font.pixelSize: 14
            }

            MouseArea {
                id: trashMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    deviceDelegate.menu.cancelClose()
                    deviceDelegate.modelData.forget()
                }
            }
        }
    }

    MouseArea {
        id: deviceMouse
        anchors.fill: parent
        hoverEnabled: !deviceDelegate.isConnecting
        enabled: !deviceDelegate.isConnecting
        cursorShape: Qt.PointingHandCursor
        z: -1
        onClicked: {
            deviceDelegate.menu.cancelClose()
            const dev = deviceDelegate.modelData
            if (dev.connected) dev.disconnect()
            else dev.connect()
        }
    }
}
