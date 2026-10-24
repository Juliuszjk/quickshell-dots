pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Services.SystemTray
import ".."

// Tray — system tray icons (minus `hiddenItems`), sharing one TrayMenu.

Item {
    id: root
    
    required property var barPalette
    property var hiddenItems: ["spotify","nm-applet"]
    property Item overlay: null   // Bar's menu layer, where the dropdown is drawn

    implicitWidth: trayContainer.width
    implicitHeight: trayContainer.height

    TrayMenu {
        id: sharedTrayMenu
        trayItem: trayContainer
        overlay:  root.overlay
    }

    Rectangle {
        id: trayContainer
        height: 34
        width: trayRow.implicitWidth + 24
        color: "transparent"

        // Same colour as the other pills; while the dropdown is shown it draws
        // this background as part of its shape
        Rectangle {
            anchors.fill: parent
            radius:  height / 2
            color:   root.barPalette.pillBg
            visible: !sharedTrayMenu.isVisible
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
