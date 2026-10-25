import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc

// TrayMenu — dropdown for a tray icon's DBus menu (QsMenuOpener); submenus open
// in a TraySubMenu. The first row pins / unpins the icon (Svc.TrayPins).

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

    // ── PIN ───────────────────────────────────────────────────────────────────
    readonly property string targetId: currentTarget && currentTarget.modelData ? currentTarget.modelData.id : ""
    readonly property bool   targetPinned: Svc.TrayPins.isPinned(targetId)

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 32
        color:  pinMouse.containsMouse ? Theme.bgItemHover : "transparent"
        radius: 6

        RowLayout {
            anchors.fill: parent
            anchors.margins: 6
            spacing: 8

            Text {
                text:           root.targetPinned ? "󰐄" : "󰐃"
                color:          Theme.accent
                font.family:    Theme.iconFont
                font.pixelSize: 15
                Layout.preferredWidth: 16
                horizontalAlignment: Text.AlignHCenter
            }
            Text {
                text:           root.targetPinned ? "Unpin from bar" : "Pin to bar"
                color:          Theme.fgMain
                font.family:    Theme.textFont
                font.pixelSize: 13
                Layout.fillWidth: true
            }
        }

        MouseArea {
            id: pinMouse
            anchors.fill: parent
            hoverEnabled: true
            onEntered: { root.cancelClose(); mainSubmenu.isOpen = false }
            onClicked: Svc.TrayPins.toggle(root.targetId)
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.leftMargin:  8
        Layout.rightMargin: 8
        color: Theme.border
    }

    Repeater {
        model: menuOpener.children

        Rectangle {
            id: menuItemRect
            property var entry: modelData
            
            Layout.fillWidth: true
            Layout.preferredHeight: entry.isSeparator ? 1 : 32
            implicitWidth: entry.isSeparator ? 0 : itemRow.implicitWidth + 12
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
                id: itemRow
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
                    Layout.maximumWidth: 360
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
