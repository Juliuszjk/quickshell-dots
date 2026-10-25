import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../theme.js" as Theme
import "../../../utils"

// TraySubMenu — popup next to the TrayMenu for one nested tray submenu.

PopupWindow {
    id: root

    property var menuHandle: null
    property Item anchorItem: null
    property bool isOpen: false
    property var parentMenu: null

    visible: isOpen && anchorItem !== null && menuHandle !== null
    color: "transparent"

    // Shift Y anchor to match row bounds rather than absolute top
    anchor {
        item: root.anchorItem
        edges: Edges.Right | Edges.Top
        gravity: Edges.Right | Edges.Bottom
    }

    implicitWidth: bgRect.implicitWidth
    implicitHeight: bgRect.implicitHeight

    QsMenuOpener {
        id: menuOpener
        menu: root.menuHandle
    }

    Rectangle {
        id: bgRect
        color: Colors.bg
        border.color: Theme.border
        border.width: 1
        radius: Theme.radiusInner

        implicitWidth: Math.max(200, menuColumn.implicitWidth + 16)
        implicitHeight: Math.max(40, menuColumn.implicitHeight + 16)

        HoverHandler {
            onHoveredChanged: {
                if (hovered && root.parentMenu) {
                    root.parentMenu.cancelClose()
                } else if (!hovered && root.parentMenu) {
                    root.parentMenu.scheduleClose()
                }
            }
        }

        ColumnLayout {
            id: menuColumn
            anchors.centerIn: parent
            spacing: 4
            
            Item { Layout.fillWidth: true }

            Repeater {
                model: menuOpener.children

                Rectangle {
                    id: childMenuItemRect
                    property var entry: modelData
                    
                    readonly property bool isSep: entry ? entry.isSeparator : false
                    readonly property bool hasChil: entry ? entry.hasChildren : false
                    readonly property bool isEnab: entry ? entry.enabled : false
                    readonly property string eIcon: (entry && entry.icon) ? entry.icon : ""
                    readonly property string eText: (entry && entry.text) ? entry.text : ""

                    Layout.fillWidth: true
                    Layout.preferredHeight: isSep ? 1 : 32
                    Layout.minimumWidth: 180
                    implicitWidth: isSep ? 0 : childRow.implicitWidth + 12
                    color: itemMouse.containsMouse && !isSep ? Theme.bgItemHover : "transparent"
                    radius: 6
                    visible: entry !== null

                    Rectangle {
                        visible: parent.isSep
                        anchors.centerIn: parent
                        width: parent.width - 16
                        height: 1
                        color: Theme.border
                    }

                    RowLayout {
                        id: childRow
                        anchors.fill: parent
                        anchors.margins: 6
                        visible: !parent.isSep
                        spacing: 8

                        Image {
                            source: parent.parent.eIcon
                            Layout.preferredWidth: 16
                            Layout.preferredHeight: 16
                            sourceSize: Qt.size(32, 32)
                            visible: parent.parent.eIcon !== ""
                        }

                        Text {
                            text: parent.parent.eText
                            color: parent.parent.isEnab ? Theme.fgMain : Theme.fgMuted
                            font.family: Theme.textFont
                            font.pixelSize: 13
                            Layout.fillWidth: true
                            Layout.maximumWidth: 360
                            elide: Text.ElideRight
                        }

                        Text {
                            text: parent.parent.hasChil ? "▶" : ""
                            color: Theme.fgMuted
                            font.family: Theme.textFont
                            font.pixelSize: 10
                            visible: parent.parent.hasChil
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: parent.isEnab && !parent.isSep
                        
                        onClicked: {
                            if (childMenuItemRect.entry && !childMenuItemRect.hasChil) {
                                childMenuItemRect.entry.triggered()
                                root.isOpen = false
                                if (root.parentMenu) root.parentMenu.targetItem = null
                            }
                        }
                        
                        onEntered: {
                            if (root.parentMenu) root.parentMenu.cancelClose()

                            if (childMenuItemRect.hasChil) {
                                childSubmenuLoader.active = true
                                if (childSubmenuLoader.item) {
                                    childSubmenuLoader.item.parentMenu = root.parentMenu
                                    childSubmenuLoader.item.anchorItem = childMenuItemRect
                                    childSubmenuLoader.item.menuHandle = childMenuItemRect.entry
                                    childSubmenuLoader.item.isOpen = true
                                }
                            } else {
                                if (childSubmenuLoader.item) {
                                    childSubmenuLoader.item.isOpen = false
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Loader {
        id: childSubmenuLoader
        active: false
        source: "TraySubMenu.qml"
    }
}
