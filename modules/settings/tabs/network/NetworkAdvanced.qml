import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Services

Item {
    id: advancedRoot
    property var activeNetwork: null
    signal closeRequested()
    
    property int currentTab: 0

    Connections {
        target: advancedRoot
        function onVisibleChanged() {
            if (advancedRoot.visible) {
                currentTab = 0
                loadDetails()
            }
        }
    }

    Connections {
        target: advancedRoot
        function onActiveNetworkChanged() {
            if (advancedRoot.visible) {
                loadDetails()
            }
        }
    }

    function loadDetails() {
        if (!activeNetwork) return;
        
        eapPassInput.text = "";
        
        Services.Nmcli.getAdvancedProfile(activeNetwork.ssid, details => {
            bssidInput.text = details ? (details.bssid || "") : "";
            ipv4DnsInput.text = details ? (details.ipv4Dns || "") : "";
            eapUserInput.text = details ? (details.eapUser || "") : "";
            
            let secType = "WPA/WPA2 Personal";
            if (details && details.securityType) {
                secType = details.securityType;
            } else if (activeNetwork.security) {
                let secLower = activeNetwork.security.toLowerCase();
                if (secLower.includes("802.1x") || secLower.includes("enterprise")) {
                    secType = "WPA/WPA2 Enterprise";
                } else if (secLower === "none" || secLower === "") {
                    secType = "None";
                }
            }
            
            let secIdx = securityCombo.model.indexOf(secType);
            securityCombo.currentIndex = secIdx >= 0 ? secIdx : 1;
            
            // EAP Auth
            let authIdx = eapAuthCombo.model.indexOf(details && details.eapAuth ? details.eapAuth.toUpperCase() : "PEAP");
            eapAuthCombo.currentIndex = authIdx >= 0 ? authIdx : 1;
            
            // EAP Inner
            let innerIdx = eapInnerCombo.model.indexOf(details && details.eapInner ? details.eapInner.toUpperCase() : "MSCHAPV2");
            eapInnerCombo.currentIndex = innerIdx >= 0 ? innerIdx : 1;
            
            // IPv4 & IPv6
            let ipv4Idx = (details && details.ipv4Method === "manual") ? 1 : 0;
            ipv4MethodCombo.currentIndex = ipv4Idx;
            
            let ipv6Idx = (details && details.ipv6Method === "ignore") ? 1 : 0;
            ipv6MethodCombo.currentIndex = ipv6Idx;
        });
    }

    function applyChanges() {
        if (!activeNetwork) return;
        
        let config = {
            bssid: bssidInput.text.trim(),
            securityType: securityCombo.currentText,
            eapAuth: eapAuthCombo.currentText.toLowerCase(),
            eapInner: eapInnerCombo.currentText.toLowerCase(),
            eapUser: eapUserInput.text.trim(),
            eapPassword: eapPassInput.text,
            ipv4Method: ipv4MethodCombo.currentText,
            ipv4Dns: ipv4DnsInput.text.trim(),
            ipv6Method: ipv6MethodCombo.currentText
        };
        
        Services.Nmcli.applyAdvancedProfile(activeNetwork.ssid, config, res => {
            if (res && !res.success) {
                console.warn("Failed to apply advanced network profile:", res.error);
                // W przyszłości można tu dodać wywołanie powiadomienia o błędzie
            }
            advancedRoot.closeRequested();
        });
    }

    // Niestandardowy ComboBox zintegrowany z Theme
    component StyledComboBox : ComboBox {
        id: control
        font.family: Theme.textFont
        font.pixelSize: 14
        
        background: Rectangle {
            color: Theme.bgItem
            radius: 6
            border.width: 1
            border.color: control.activeFocus ? Theme.accent : Theme.outline
        }
        
        contentItem: Text {
            leftPadding: 10
            text: control.displayText
            font: control.font
            color: Theme.fgMain
            verticalAlignment: Text.AlignVCenter
        }
        
        indicator: Text {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: "󰅂"
            color: Theme.fgMuted
            font.family: Theme.iconFont
            font.pixelSize: 18
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 15

        RowLayout {
            Layout.fillWidth: true
            spacing: 5

            Repeater {
                model: ["Details", "Security", "Identity", "IPv4", "IPv6"]
                
                Rectangle {
                    Layout.fillWidth: true
                    height: 35
                    radius: 6
                    color: currentTab === index ? Theme.accent : (tabMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem)
                    
                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        color: currentTab === index ? Theme.fgOnAccent : Theme.fgMain
                        font.family: Theme.textFont
                        font.pixelSize: 12
                        font.bold: currentTab === index
                    }
                    
                    MouseArea {
                        id: tabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: currentTab = index
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "transparent"
            
            StackLayout {
                anchors.fill: parent
                currentIndex: currentTab

                // 0: Details
                ColumnLayout {
                    spacing: 12
                    RowLayout { 
                        Text { text: "SSID:"; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14; Layout.preferredWidth: 80 }
                        TextField { 
                            Layout.fillWidth: true; 
                            text: activeNetwork ? activeNetwork.ssid : ""; 
                            readOnly: true;
                            font.family: Theme.textFont; font.pixelSize: 14; color: Theme.fgMain; padding: 10; 
                            background: Rectangle { color: Theme.bgItem; radius: 6; border.width: 1; border.color: Theme.outline } 
                        } 
                    }
                    RowLayout { 
                        Text { text: "BSSID:"; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14; Layout.preferredWidth: 80 }
                        TextField { 
                            id: bssidInput
                            Layout.fillWidth: true; 
                            placeholderText: "00:11:22:33:44:55"; 
                            font.family: Theme.textFont; font.pixelSize: 14; color: Theme.fgMain; padding: 10; 
                            background: Rectangle { color: Theme.bgItem; radius: 6; border.width: 1; border.color: bssidInput.activeFocus ? Theme.accent : Theme.outline } 
                        } 
                    }
                    Item { Layout.fillHeight: true }
                }

                // 1: Security
                ColumnLayout {
                    spacing: 12
                    RowLayout { 
                        Text { text: "Type:"; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14; Layout.preferredWidth: 80 }
                        StyledComboBox { 
                            id: securityCombo
                            Layout.fillWidth: true; 
                            model: ["None", "WPA/WPA2 Personal", "WPA/WPA2 Enterprise"] 
                        } 
                    }
                    Item { Layout.fillHeight: true }
                }

                // 2: Identity
                ColumnLayout {
                    spacing: 12
                    RowLayout { 
                        Text { text: "Auth:"; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14; Layout.preferredWidth: 100 } 
                        StyledComboBox { 
                            id: eapAuthCombo
                            Layout.fillWidth: true; 
                            model: ["TTLS", "PEAP", "TLS"] 
                        } 
                    }
                    RowLayout { 
                        Text { text: "Inner:"; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14; Layout.preferredWidth: 100 } 
                        StyledComboBox { 
                            id: eapInnerCombo
                            Layout.fillWidth: true; 
                            model: ["PAP", "MSCHAPv2"] 
                        } 
                    }
                    RowLayout { 
                        Text { text: "User:"; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14; Layout.preferredWidth: 100 } 
                        TextField { 
                            id: eapUserInput
                            Layout.fillWidth: true; placeholderText: "user@domain.com"; font.family: Theme.textFont; font.pixelSize: 14; color: Theme.fgMain; padding: 10; 
                            background: Rectangle { color: Theme.bgItem; radius: 6; border.width: 1; border.color: eapUserInput.activeFocus ? Theme.accent : Theme.outline } 
                        } 
                    }
                    RowLayout { 
                        Text { text: "Pass:"; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14; Layout.preferredWidth: 100 } 
                        TextField { 
                            id: eapPassInput
                            Layout.fillWidth: true; echoMode: TextInput.Password; font.family: Theme.textFont; font.pixelSize: 14; color: Theme.fgMain; padding: 10; 
                            background: Rectangle { color: Theme.bgItem; radius: 6; border.width: 1; border.color: eapPassInput.activeFocus ? Theme.accent : Theme.outline } 
                        } 
                    }
                    Item { Layout.fillHeight: true }
                }

                // 3: IPv4
                ColumnLayout {
                    spacing: 12
                    RowLayout { 
                        Text { text: "Method:"; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14; Layout.preferredWidth: 80 } 
                        StyledComboBox { 
                            id: ipv4MethodCombo
                            Layout.fillWidth: true; 
                            model: ["DHCP", "Manual"] 
                        } 
                    }
                    RowLayout { 
                        Text { text: "DNS:"; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14; Layout.preferredWidth: 80 } 
                        TextField { 
                            id: ipv4DnsInput
                            Layout.fillWidth: true; placeholderText: "8.8.8.8, 1.1.1.1"; font.family: Theme.textFont; font.pixelSize: 14; color: Theme.fgMain; padding: 10; 
                            background: Rectangle { color: Theme.bgItem; radius: 6; border.width: 1; border.color: ipv4DnsInput.activeFocus ? Theme.accent : Theme.outline } 
                        } 
                    }
                    Item { Layout.fillHeight: true }
                }

                // 4: IPv6
                ColumnLayout {
                    spacing: 12
                    RowLayout { 
                        Text { text: "Method:"; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14; Layout.preferredWidth: 80 } 
                        StyledComboBox { 
                            id: ipv6MethodCombo
                            Layout.fillWidth: true; 
                            model: ["Automatic", "Disabled"] 
                        } 
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Item { Layout.fillWidth: true }
            Rectangle {
                width: 100; height: 35; radius: 6
                color: cancelMouse.containsMouse ? Theme.bgItemHover : "transparent"
                border.color: Theme.outline; border.width: 1
                Text { anchors.centerIn: parent; text: "Cancel"; color: Theme.fgMain; font.family: Theme.textFont; font.pixelSize: 14 }
                MouseArea { 
                    id: cancelMouse
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; 
                    onClicked: advancedRoot.closeRequested() 
                }
            }
            Rectangle {
                width: 100; height: 35; radius: 6
                color: applyMouse.containsMouse ? Theme.primary : Theme.accent
                Text { anchors.centerIn: parent; text: "Apply"; color: Theme.fgOnAccent; font.family: Theme.textFont; font.pixelSize: 14; font.bold: true }
                MouseArea { 
                    id: applyMouse
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; 
                    onClicked: applyChanges() 
                }
            }
        }
    }
}
