import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Services

Item {
    id: basicSettingsRoot
    property var activeNetwork: null
    signal openAdvancedRequested()

    property string netPassword: ""
    property bool optAutoConnect: true

    Connections {
        target: basicSettingsRoot
        function onActiveNetworkChanged() {
            netPassword = ""
            basicPassInput.text = ""
            optAutoConnect = true 
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        // PASSWORD FIELD
        TextField {
            id: basicPassInput
            visible: activeNetwork && activeNetwork.security !== "" && !Services.Network.hasSavedProfile(activeNetwork.ssid)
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

        // AUTO-CONNECT TOGGLE 
        Rectangle {
            Layout.fillWidth: true
            height: 45; radius: 8
            color: autoConnectMouse.containsMouse ? Theme.bgItemHover : "transparent"
            border.width: 1
            border.color: optAutoConnect ? Theme.accent : Theme.outline
            
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15
                anchors.rightMargin: 15
                spacing: 12

                Text { 
                    text: optAutoConnect ? "󰘿" : "󰙀" 
                    color: optAutoConnect ? Theme.accent : Theme.fgMain
                    font.family: Theme.iconFont; font.pixelSize: 18
                    Layout.alignment: Qt.AlignVCenter
                }
                Text { 
                    text: "Connect Automatically"
                    color: Theme.fgMain
                    font.family: Theme.textFont; font.pixelSize: 16;
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    elide: Text.ElideRight
                }
                Rectangle {
                    width: 36; height: 20; radius: 10
                    Layout.alignment: Qt.AlignVCenter
                    color: optAutoConnect ? Theme.accent : Theme.bgItem
                    Rectangle { 
                        width: 16; height: 16; radius: 8; y: 2; x: optAutoConnect ? 18 : 2; color: Theme.bgCard;
                        Behavior on x { NumberAnimation { duration: 150 } } 
                    }
                }
            }
            
            MouseArea {
                id: autoConnectMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: optAutoConnect = !optAutoConnect
            }
        }

        // CONNECT / DISCONNECT BUTTON
        Rectangle {
            Layout.fillWidth: true
            height: 45; radius: 8
            color: activeNetwork && activeNetwork.active ? Theme.bgItem : Theme.accent
            
            Text {
                anchors.centerIn: parent
                text: (activeNetwork && activeNetwork.active) ? "Disconnect" : "Connect"
                color: activeNetwork && activeNetwork.active ? Theme.fgMain : Theme.fgOnAccent
                font.family: Theme.textFont; font.pixelSize: 16; font.bold: true
                elide: Text.ElideRight
            }
            
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: connectAction()
            }
        }

        // FORGET BUTTON
        Rectangle {
            visible: activeNetwork && Services.Network.hasSavedProfile(activeNetwork.ssid)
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
                    text: "Forget Network"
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
                onClicked: if (activeNetwork) Services.Network.forgetNetwork(activeNetwork.ssid)
            }
        }

        Item { Layout.fillHeight: true }
    }

    function connectAction() {
        if (!activeNetwork) return
        if (activeNetwork.active) {
            Services.Network.disconnectFromNetwork()
            return
        }

        let isEnterprise = activeNetwork.security && (activeNetwork.security.toLowerCase().includes("802.1x") || activeNetwork.security.toLowerCase().includes("enterprise"))
        if (isEnterprise && !Services.Network.hasSavedProfile(activeNetwork.ssid)) {
            basicSettingsRoot.openAdvancedRequested()
            return
        }

        if (typeof Services.Network.pendingConnection !== "undefined") {
            Services.Network.pendingConnection = activeNetwork
        }

        let action = Services.Network.hasSavedProfile(activeNetwork.ssid) ? "modify" : "add"
        let args = [
            "connection", action, 
            (action === "modify" ? activeNetwork.ssid : "type"), (action === "modify" ? "connection.autoconnect" : "wifi"),
            (action === "modify" ? (optAutoConnect ? "yes" : "no") : "con-name")
        ]
        
        if (action === "add") {
            args.push(activeNetwork.ssid, "ifname", Services.Hardware.wifiIface, "ssid", activeNetwork.ssid, "connection.autoconnect", optAutoConnect ? "yes" : "no")
        }

        if (netPassword !== "") {
            args.push("wifi-sec.key-mgmt", "wpa-psk", "wifi-sec.psk", netPassword)
        }
        
        Services.Nmcli.executeCommand(args, res => {
            Services.Nmcli.executeCommand(["connection", "up", activeNetwork.ssid], r => {
                if (typeof Services.Network.pendingConnection !== "undefined") {
                    Services.Network.pendingConnection = null
                }
                Services.Network.rescanWifi()
            })
        })
    }
}
