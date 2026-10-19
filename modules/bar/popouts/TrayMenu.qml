import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import ".."
import "../../../theme.js" as Theme

// TrayMenu — dropdown for a tray icon's DBus menu (QsMenuOpener); submenus open
// in a TraySubMenu.

BarDropdownMenu {
    id: root

    minMenuW: 200

    property var menuHandle: null
    property var targetItem: null
    property var currentTarget: null
    property var trayItem: null

    anchorItem: trayItem
    triggerItem: targetItem ? trayItem : null

    onTargetItemChanged: {
        if (targetItem) {
            currentTarget = targetItem
            cancelClose()
        } else {
            scheduleClose()
            mainSubmenu.isOpen = false
        }
    }

    onRequestClose: {
        root.targetItem = null
        mainSubmenu.isOpen = false
    }

    QsMenuOpener {
        id: menuOpener
        menu: root.menuHandle
    }

    TraySubMenu {
        id: mainSubmenu
        parentMenu: root
    }

    Repeater {
        model: menuOpener.children

        Rectangle {
            id: menuItemRect
            property var entry: modelData
            
            Layout.fillWidth: true
            Layout.preferredHeight: entry.isSeparator ? 1 : 32
            color: itemMouse.containsMouse && !entry.isSeparator ? Theme.bgItemHover : "transparent"
            radius: 6

            Rectangle {
                visible: entry.isSeparator
                anchors.centerIn: parent
                width: parent.width - 16
                height: 1
                color: Theme.border
            }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 6
                visible: !entry.isSeparator
                spacing: 8

                Image {
                    source: entry.icon || ""
                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    sourceSize: Qt.size(32, 32)
                    visible: entry.icon !== ""
                }

                Text {
                    text: entry.text || ""
                    color: entry.enabled ? Theme.fgMain : Theme.fgMuted
                    font.family: Theme.textFont
                    font.pixelSize: 13
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Text {
                    text: entry.hasChildren ? "▶" : ""
                    color: Theme.fgMuted
                    font.family: Theme.textFont
                    font.pixelSize: 10
                    visible: entry.hasChildren
                }
            }

            MouseArea {
                id: itemMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: entry.enabled && !entry.isSeparator
                
                onClicked: {
                    if (!entry.hasChildren) {
                        entry.triggered()
                        root.targetItem = null
                        mainSubmenu.isOpen = false
                    }
                }
                
                onEntered: {
                    root.cancelClose()
                    
                    if (entry.hasChildren) {
                        mainSubmenu.anchorItem = menuItemRect
                        mainSubmenu.menuHandle = entry
                        mainSubmenu.isOpen = true
                    } else {
                        mainSubmenu.isOpen = false
                    }
                }
            }
        }
    }
}
