import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Svc
import "../../../../components/controls"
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

    // Back, only in the narrow one-pane layout
    IconButton {
        z: 10
        anchors { top: parent.top; left: parent.left; margins: 15 }
        visible: isMobile && rootTab.activeNetwork !== null
        icon:    "󰁍"
        onClicked: {
            showAdvanced = false
            rootTab.clearSelection()
        }
    }

    // Advanced settings
    IconButton {
        z: 10
        anchors { top: parent.top; right: parent.right; margins: 15 }
        visible: rootTab.activeNetwork !== null
        icon:         "󰒓"
        iconColor:    showAdvanced ? Theme.accent : Theme.fgMain
        iconRotation: showAdvanced ? 90 : 0
        onClicked:    showAdvanced = !showAdvanced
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
                text: rootTab.activeNetwork ? Svc.Network.signalIcon(Svc.Network.strengthOf(rootTab.activeNetwork)) : "󰤯"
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
