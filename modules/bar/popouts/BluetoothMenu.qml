import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import ".."
import "../../../theme.js" as Theme

BarDropdownMenu {
    id: root

    required property var barPalette

    signal requestSettingsOpen()
    menuBgColor: barPalette.bg

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btEnabled: adapter?.enabled ?? false
    readonly property var deviceList: [...Bluetooth.devices.values]
    readonly property int connectedCount: deviceList.filter(d => d.connected).length

    function deviceTypeIcon(icon) {
        const i = (icon || "").toLowerCase()
        if (i.includes("headset") || i.includes("headphone")) return "󰋋"
        if (i.includes("speaker") || i.includes("audio")) return "󰓃"
        if (i.includes("phone")) return "󰄜"
        if (i.includes("mouse")) return "󰍽"
        if (i.includes("keyboard")) return "󰌌"
        if (i.includes("laptop") || i.includes("computer")) return "󰟀"
        if (i.includes("watch")) return "󰖉"
        if (i.includes("display") || i.includes("tv") || i.includes("video")) return "󰍹"
        if (i.includes("camera")) return "󰄀"
        return "󰂯"
    }

    function batteryIcon(level) {
        if (level >= 0.95) return "󰂀"
        if (level >= 0.7)  return "󰂀"
        if (level >= 0.4)  return "󰁾"
        if (level >= 0.15) return "󰁻"
        return "󰂃"
    }

    // ── Header ────────────────────────────────────────────────────────────────
    Text {
        text: qsTr("Bluetooth")
        color: Theme.fgMain
        font.family: Theme.textFont
        font.pixelSize: 15
        font.bold: true
        Layout.fillWidth: true
        Layout.topMargin: 2
        Layout.leftMargin: 2
    }

    // ── Enabled toggle ────────────────────────────────────────────────────────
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

        Rectangle {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 20
            radius: 10
            color: root.btEnabled ? Theme.accent : Theme.bgItem

            Rectangle {
                width: 16; height: 16; radius: 8; y: 2
                x: root.btEnabled ? parent.width - width - 2 : 2
                color: root.btEnabled ? Theme.textOnAccent : Theme.fgMuted
                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: { 
                    // Unblock rfkill before enabling adapter
                    if (!root.btEnabled) unblockBtProc.running = true;
                    if (root.adapter) root.adapter.enabled = !root.adapter.enabled;
                }
            }

            Process {
                id: unblockBtProc
                command: ["rfkill", "unblock", "bluetooth"]
            }
        }
    }

    // ── Discovering toggle ────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 30
        spacing: 6

        Text {
            text: qsTr("Discovering")
            color: root.btEnabled ? Theme.fgMain : Theme.fgMuted
            font.family: Theme.textFont
            font.pixelSize: 13
            Layout.fillWidth: true
            Layout.leftMargin: 2
        }

        Rectangle {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 20
            radius: 10
            opacity: root.btEnabled ? 1.0 : 0.4
            color: (root.adapter?.discovering ?? false) ? Theme.accent : Theme.bgItem

            Rectangle {
                width: 16; height: 16; radius: 8; y: 2
                x: (root.adapter?.discovering ?? false) ? parent.width - width - 2 : 2
                color: (root.adapter?.discovering ?? false) ? Theme.textOnAccent : Theme.fgMuted
                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.btEnabled
                cursorShape: Qt.PointingHandCursor
                onClicked: { if (root.adapter) root.adapter.discovering = !root.adapter.discovering }
            }
        }
    }

    Text {
        visible: root.btEnabled
        text: root.connectedCount > 0
            ? qsTr("%1 devices available (%2 connected)").arg(root.deviceList.length).arg(root.connectedCount)
            : qsTr("%1 devices available").arg(root.deviceList.length)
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

    // ── Saved Devices ─────────────────────────────────────────────────────────
    Repeater {
        model: ScriptModel {
            values: {
                if (!root.btEnabled) return [];
                return [...Bluetooth.devices.values]
                    .filter(d => d.paired || d.bonded)
                    .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name));
            }
        }
        delegate: deviceDelegateComp
    }

    // ── Dynamic Separator ─────────────────────────────────────────────────────
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        color: Theme.border
        // Show only if both saved and unsaved devices exist simultaneously
        visible: {
            if (!root.btEnabled) return false;
            const devs = [...Bluetooth.devices.values];
            const hasPaired = devs.some(d => d.paired || d.bonded);
            const hasUnpaired = devs.some(d => !(d.paired || d.bonded));
            return hasPaired && hasUnpaired;
        }
    }

    // ── Available Devices ─────────────────────────────────────────────────────
    Repeater {
        model: ScriptModel {
            values: {
                if (!root.btEnabled) return [];
                return [...Bluetooth.devices.values]
                    .filter(d => !(d.paired || d.bonded))
                    .sort((a, b) => a.name.localeCompare(b.name))
                    .slice(0, 8);
            }
        }
        delegate: deviceDelegateComp
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.topMargin: 4
        color: Theme.border
    }

    // ── Open Settings (Bluetooth tab = index 2) ───────────────────────────────
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 36
        radius: 18
        color: settingsMouse.containsMouse ? Theme.accent : Theme.bgItem

        RowLayout {
            anchors.centerIn: parent
            spacing: 8

            Text {
                text: "󰒓"
                color: settingsMouse.containsMouse ? Theme.textOnAccent : Theme.fgMain
                font.family: Theme.iconFont
                font.pixelSize: 15
            }

            Text {
                text: qsTr("Open settings")
                color: settingsMouse.containsMouse ? Theme.textOnAccent : Theme.fgMain
                font.family: Theme.textFont
                font.pixelSize: 13
            }
        }

        MouseArea {
            id: settingsMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.cancelClose()
                root.requestSettingsOpen()
            }
        }
    }

    // ── Single Device Delegate (Component) ────────────────────────────────────
    Component {
        id: deviceDelegateComp

        Rectangle {
            id: deviceDelegate

            required property BluetoothDevice modelData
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
                    text: root.deviceTypeIcon(deviceDelegate.modelData.icon)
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
                    text: root.batteryIcon(deviceDelegate.modelData.battery)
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
                            root.cancelClose()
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
                            root.cancelClose()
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
                    root.cancelClose()
                    const dev = deviceDelegate.modelData
                    if (dev.connected) dev.disconnect()
                    else dev.connect()
                }
            }
        }
    }
}
