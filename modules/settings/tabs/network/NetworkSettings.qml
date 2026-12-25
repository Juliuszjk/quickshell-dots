import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Svc
import "../../../../components/controls"

// NetworkSettings — connect / disconnect a network, password, auto-connect,
// forget.

Item {
    id: basicSettingsRoot
    property var activeNetwork: null
    signal openAdvancedRequested()

    property string netPassword: ""
    property bool optAutoConnect: true

    // A saved network shows its real autoconnect setting, a new one defaults to on
    Connections {
        target: basicSettingsRoot
        function onActiveNetworkChanged() {
            netPassword = ""
            basicPassInput.text = ""
            optAutoConnect = true
            const net = activeNetwork
            if (net && net.known) {
                Svc.Network.getProfileSettings(net.name, p => {
                    if (activeNetwork === net) optAutoConnect = p.settings["connection.autoconnect"] !== "no"
                })
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        // PASSWORD FIELD
        TextField {
            id: basicPassInput
            visible: activeNetwork && Svc.Network.isSecure(activeNetwork) && !Svc.Network.isEnterprise(activeNetwork) && !activeNetwork.known
            Layout.fillWidth: true
            placeholderText: "Password"
            echoMode: TextInput.Password
            font.family: Theme.textFont; font.pixelSize: 16; color: Theme.fgMain; padding: 12
            verticalAlignment: TextInput.AlignVCenter
            background: Rectangle { 
                color: Theme.bgItem; radius: 8; border.width: 1; 
                border.color: basicPassInput.activeFocus ? Theme.accent : Theme.outline 
            }
            onTextChanged: netPassword = text
            onAccepted: connectAction()
        }
        
        Item { visible: basicPassInput.visible; Layout.preferredHeight: 5 }

        ActionRow {
            on:   optAutoConnect
            icon: on ? "󰘿" : "󰙀"
            text: "Connect Automatically"
            onClicked: optAutoConnect = !optAutoConnect

            Toggle {
                compact: true
                checked: optAutoConnect
                onToggled: optAutoConnect = !optAutoConnect
            }
        }

        // CONNECT / DISCONNECT BUTTON
        Rectangle {
            Layout.fillWidth: true
            height: 45; radius: 8
            color: activeNetwork && activeNetwork.connected ? Theme.bgItem : Theme.accent
            
            Text {
                anchors.centerIn: parent
                text: (activeNetwork && activeNetwork.connected) ? "Disconnect" : "Connect"
                color: activeNetwork && activeNetwork.connected ? Theme.fgMain : Theme.fgOnAccent
                font.family: Theme.textFont; font.pixelSize: 16; font.bold: true
                elide: Text.ElideRight
            }
            
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: connectAction()
            }
        }

        ActionRow {
            visible: activeNetwork && activeNetwork.known
            Layout.topMargin: 10
            danger: true
            icon:   "󰆴"
            text:   "Forget Network"
            onClicked: if (activeNetwork) Svc.Network.forget(activeNetwork)
        }

        Item { Layout.fillHeight: true }
    }

    function connectAction() {
        if (!activeNetwork) return
        if (activeNetwork.connected) {
            Svc.Network.disconnect(activeNetwork)
            return
        }

        // A new enterprise (EAP) network needs identity settings first
        if (Svc.Network.isEnterprise(activeNetwork) && !activeNetwork.known) {
            basicSettingsRoot.openAdvancedRequested()
            return
        }

        if (activeNetwork.known) Svc.Network.connectSaved(activeNetwork, optAutoConnect)
        else                     Svc.Network.connectNew(activeNetwork, netPassword, optAutoConnect)
    }
}
