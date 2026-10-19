pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Services.SystemTray
import ".."
import "../../../theme.js" as Theme

// Tray — system tray icons (minus `hiddenItems`), sharing one TrayMenu.

Item {
    id: root
    
    property var hiddenItems: ["spotify","nm-applet"]

    implicitWidth: trayContainer.width
    implicitHeight: trayContainer.height

    TrayMenu {
        id: sharedTrayMenu
        trayItem: trayContainer
    }

    Rectangle {
        id: trayContainer
        height: 34
        width: trayRow.implicitWidth + 24
        color: "transparent"

        Item {
            anchors.fill: parent
            clip: true

            Rectangle {
                width: parent.width
                height: sharedTrayMenu.open ? parent.height + 17 : parent.height
                radius: 17
                color: Theme.bgPanel
                Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
            }
        }

        HoverHandler {
            onHoveredChanged: {
                if (!hovered) {
                    sharedTrayMenu.scheduleClose()
                } else {
                    sharedTrayMenu.cancelClose()
                }
            }
        }

        Row {
            id: trayRow
            anchors.centerIn: parent
            spacing: 10

            Repeater {
                model: SystemTray.items

                delegate: TrayItem {
                    sharedTrayMenu: sharedTrayMenu
                    hiddenItems: root.hiddenItems
                }
            }
        }
    }
}
