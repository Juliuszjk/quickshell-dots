import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../../theme.js" as Theme
import "../../../services" as Svc

// NetworkMenuItem — one Wi-Fi network in the bar's NetworkMenu: signal, lock,
// name and a connect / disconnect button. A new WPA network asks for its password
// inline; a new enterprise (EAP) one opens Settings instead.

Rectangle {
    id: networkDelegate

    required property var modelData
    required property var menu          // the NetworkMenu: close guard, password item
    property var network: modelData
    property bool requiresPassword: false
    onRequiresPasswordChanged: if (!requiresPassword) passwordInput.clear()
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
                text: Svc.Network.signalIcon(networkDelegate.strength)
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
                    Keys.onEscapePressed: networkDelegate.menu.requestClose()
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
                        networkDelegate.menu.activeNetworkItem = null
                    }
                }
            }
        }
    }

    // Saved or open networks connect directly; a new WPA network asks for
    // its password here; a new enterprise one (EAP) needs Settings → Advanced
    function toggleConnection() {
        networkDelegate.menu.cancelClose()
        if (network.connected) {
            Svc.Network.disconnect(network)
        } else if (network.known || !Svc.Network.isSecure(network)) {
            Svc.Network.connect(network)
        } else if (Svc.Network.isEnterprise(network)) {
            networkDelegate.menu.requestSettingsOpen()
        } else {
            networkDelegate.requiresPassword = true
            networkDelegate.menu.activeNetworkItem = networkDelegate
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
