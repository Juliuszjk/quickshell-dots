import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Svc
import "../../../../components/widgets"

// NetworkRight — the selected network: header, then its settings or the advanced
// profile editor.

Item {
    id: rightPanelRoot
    required property var rootTab
    property bool isMobile: false

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredWidth: 40
    
    property bool showAdvanced: false

    Connections {
        target: rootTab
        function onActiveNetworkChanged() {
            showAdvanced = false
        }
    }

    Connections {
        target: rightPanelRoot
        function onVisibleChanged() {
            if (!rightPanelRoot.visible) {
                showAdvanced = false
            }
        }
    }

    function getWifiIcon(strength) {
        if (strength >= 80) return "󰤨"
        if (strength >= 60) return "󰤥"
        if (strength >= 40) return "󰤢"
        if (strength >= 20) return "󰤟"
        return "󰤯"
    }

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
        visible: isMobile && rootTab.activeNetwork !== null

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
                showAdvanced = false
                rootTab.clearSelection()
            }
        }
    }

    // ── GEAR ICON ─────────────────────────────────────────────────────────────
    Rectangle {
        z: 10
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 15
        anchors.rightMargin: 15
        width: 40; height: 40; radius: 8
        color: gearMouse.containsMouse ? Theme.bgItemHover : "transparent"
        visible: rootTab.activeNetwork !== null

        Text {
            anchors.centerIn: parent
            text: "󰒓"
            font.family: Theme.iconFont
            font.pixelSize: 22
            color: showAdvanced ? Theme.accent : Theme.fgMain
            
            Behavior on rotation { NumberAnimation { duration: 200 } }
            rotation: showAdvanced ? 90 : 0
        }
        
        MouseArea {
            id: gearMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: showAdvanced = !showAdvanced
        }
    }

    // ── ACTIVE NETWORK DETAILS ────────────────────────────────────────────────
    ColumnLayout {
        id: activeStateLayout
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 25
        visible: rootTab.activeNetwork !== null

        Item { Layout.preferredHeight: 10 }

        // ── HEADER ────────────────────────────────────────────────────────────
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 100; height: 100; radius: 50
            color: Theme.bgItem
            
            Text {
                anchors.centerIn: parent
                text: rootTab.activeNetwork ? getWifiIcon(Svc.Network.strengthOf(rootTab.activeNetwork)) : "󰤯"
                font.family: Theme.iconFont
                font.pixelSize: 48
                color: (rootTab.activeNetwork && rootTab.activeNetwork.connected) ? Theme.accent : Theme.fgMain
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: rootTab.activeNetwork ? rootTab.activeNetwork.name : ""
                color: Theme.fgMain
                font.family: Theme.textFont
                font.pixelSize: 22
                font.bold: true
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                Layout.fillWidth: true
                text: {
                    if (!rootTab.activeNetwork) return ""
                    if (rootTab.activeNetwork.connected) return "Connected"
                    if (rootTab.activeNetwork.known) return "Saved Network"
                    return Svc.Network.securityText(rootTab.activeNetwork)
                }
                color: (rootTab.activeNetwork && rootTab.activeNetwork.connected) ? Theme.accent : Theme.fgMuted
                font.family: Theme.textFont
                font.pixelSize: 14
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Separator {
 
            Layout.topMargin: 5; Layout.bottomMargin: 5 
        }

        // ── CONTENT SWITCHER ──────────────────────────────────────────────────
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: showAdvanced ? 1 : 0

            NetworkSettings {
                activeNetwork: rootTab.activeNetwork
                onOpenAdvancedRequested: rightPanelRoot.showAdvanced = true
            }

            NetworkAdvanced {
                activeNetwork: rootTab.activeNetwork
                onCloseRequested: rightPanelRoot.showAdvanced = false
            }
        }
    }

    // ── EMPTY STATE ───────────────────────────────────────────────────────────
    ColumnLayout {
        id: emptyStateLayout
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        visible: rootTab.activeNetwork === null
        spacing: 15
        
        Item { Layout.fillHeight: true }
        
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "󰤯"
            color: Theme.outline
            font.family: Theme.iconFont
            font.pixelSize: 64
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Select a network to view details"
            color: Theme.fgMuted
            font.family: Theme.textFont
            font.pixelSize: 16
        }
        
        Item { Layout.fillHeight: true }
    }
}
