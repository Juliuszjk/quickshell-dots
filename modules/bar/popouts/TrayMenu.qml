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
    // The tray item (not its icon, which is recreated when it's pinned) whose menu
    // shows; currentTarget stays while the menu folds away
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
    readonly property string targetId: currentTarget?.id ?? ""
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

        TrayMenuRow {
            id: menuRow
            onActivated: {
                entry.triggered()
                root.targetItem = null
                root.mainSubmenu.isOpen = false
            }
            onEntered: {
                root.cancelClose()
                if (hasChildren) {
                    root.mainSubmenu.anchorItem = menuRow
                    root.mainSubmenu.menuHandle = entry
                }
                root.mainSubmenu.isOpen = hasChildren
            }
        }
    }
}
