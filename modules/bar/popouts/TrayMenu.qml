import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc

// TrayMenu — dropdown for a tray icon's DBus menu (QsMenuOpener); submenus flow
// out of its side as TraySubMenus. The first row pins / unpins the icon (Svc.TrayPins).

BarDropdownMenu {
    id: root

    minMenuW: 200
    // Hovering on to another bar menu, the tray body is absorbed into it
    sinks:    true

    property var menuHandle: null
    property var targetItem: null
    property var currentTarget: null
    property var trayItem: null

    anchorItem: trayItem
    triggerItem: targetItem ? trayItem : null
    // The submenus are drawn beside the body: they keep it open and take input
    keepOpen:     root.mainSubmenu.chainHovered
    extraHitArea: root.mainSubmenu.chainHit

    onTargetItemChanged: {
        if (targetItem) {
            currentTarget = targetItem
            cancelClose()
        } else {
            scheduleClose()
            root.mainSubmenu.isOpen = false
        }
    }

    onRequestClose: {
        root.targetItem = null
        root.mainSubmenu.isOpen = false
    }

    QsMenuOpener {
        id: menuOpener
        menu: root.menuHandle
    }

    // Declared as a property, so it isn't laid out in the content column
    readonly property TraySubMenu mainSubmenu: TraySubMenu {
        parentMenu: root
        parentBody: root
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
            onEntered: { root.cancelClose(); root.mainSubmenu.isOpen = false }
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
                        root.mainSubmenu.isOpen = false
                    }
                }
                
                onEntered: {
                    root.cancelClose()
                    
                    if (entry.hasChildren) {
                        root.mainSubmenu.anchorItem = menuItemRect
                        root.mainSubmenu.menuHandle = entry
                        root.mainSubmenu.isOpen = true
                    } else {
                        root.mainSubmenu.isOpen = false
                    }
                }
            }
        }
    }
}
