import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme

// Sidebar — Settings tab list; collapses to icons when the window is narrow.

Rectangle {
    id: rootSidebar
    color: "transparent"

    readonly property bool isCompact: rootWindow.width < 900
    
    implicitWidth: isCompact ? 54 : 220
    Behavior on implicitWidth { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    signal tabChanged(string sourceUrl)
    property int currentIndex: 0

    function navigateTo(index) {
        const clamped = Math.max(0, Math.min(navModel.count - 1, index))
        rootSidebar.currentIndex = clamped
        rootSidebar.tabChanged(navModel.get(clamped).url)
    }

    ListModel {
        id: navModel
        ListElement { name: "Quickshell"; icon: "󰒓"; url: "tabs/quickshell/QuickshellTab.qml" }
        ListElement { name: "Network";    icon: "󰤨"; url: "tabs/network/NetworkTab.qml" }
        ListElement { name: "Bluetooth"; icon: "󰂯"; url: "tabs/bluetooth/BluetoothTab.qml" }
        ListElement { name: "Audio";     icon: "󰕾"; url: "tabs/audio/AudioTab.qml" }
        ListElement { name: "Display";   icon: "󰍹"; url: "tabs/display/DisplayTab.qml" }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.gapCard

        // Header container without the empty gap
        Item {
            Layout.topMargin: Theme.padCard
            Layout.bottomMargin: 20
            Layout.leftMargin: rootSidebar.isCompact ? 0 : Theme.padCard
            Layout.rightMargin: rootSidebar.isCompact ? 0 : Theme.padCard
            Layout.fillWidth: true
            height: 32

            // Compact mode text (Centered 'S')
            Text {
                anchors.centerIn: parent
                text: "S"
                color: Theme.fgMain
                font.family: Theme.textFont
                font.pixelSize: 28
                font.bold: true
                visible: rootSidebar.isCompact 
            }

            // Expanded mode text (Left-aligned, no gap)
            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Settings"
                color: Theme.fgMain
                font.family: Theme.textFont
                font.pixelSize: 28
                font.bold: true
                visible: !rootSidebar.isCompact
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
        }

        ListView {
            id: navList
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: navModel
            interactive: false

            delegate: Rectangle {
                width: ListView.view.width
                height: 54
                radius: Theme.radiusInner
                color: rootSidebar.currentIndex === index ? Theme.bgItemHover : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: rootSidebar.isCompact ? 0 : Theme.padCard
                    anchors.rightMargin: rootSidebar.isCompact ? 0 : Theme.padCard
                    spacing: 15

                    // Dedicated container for the icon
                    Item {
                        Layout.preferredWidth: rootSidebar.isCompact ? 54 : 24
                        Layout.fillHeight: true

                        Text {
                            anchors.centerIn: parent
                            text: model.icon
                            color: rootSidebar.currentIndex === index ? Theme.accent : Theme.fgMuted
                            font.family: Theme.iconFont
                            font.pixelSize: 22
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    // Dedicated container for the text
                    Text {
                        text: model.name
                        color: rootSidebar.currentIndex === index ? Theme.fgMain : Theme.fgMuted
                        font.family: Theme.textFont
                        font.pixelSize: 16
                        Layout.fillWidth: true
                        visible: !rootSidebar.isCompact
                        opacity: visible ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootSidebar.navigateTo(index)
                }
            }
        }
    }
}
