import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../components/power" as Power

// UserTile — profile picture, name, OS and uptime (SystemStats), and the power
// button that unfolds the power menu (PowerMenuGrid) inside the tile.

Tile {
    id: root

    property bool expanded: false

    signal powerAction(string action)

    // Follows the power menu's real height
    readonly property real menuHeight: expanded && menuLoader.item ? menuLoader.item.implicitHeight + 10 : 0
    property real shownMenuHeight: menuHeight
    Behavior on shownMenuHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    // The menu takes the keyboard (arrows, Enter, Escape) when it unfolds
    onExpandedChanged: if (expanded && menuLoader.item) {
        menuLoader.item.currentIndex = 0
        menuLoader.item.forceActiveFocus()
    }

    implicitHeight: info.implicitHeight + Theme.padCard * 2 + shownMenuHeight

    // ── CHIP ──────────────────────────────────────────────────────────────────
    component InfoChip: Rectangle {
        property string glyph: ""
        property string text:  ""

        implicitWidth:  chipRow.implicitWidth + 20
        implicitHeight: 26
        radius: 13
        color:  Theme.bgItem

        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 6
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text:           parent.parent.glyph
                font.family:    Theme.iconFont
                font.pixelSize: 13
                color:          Theme.accent
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text:           parent.parent.text
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMain
            }
        }
    }

    // ── INFO ROW ──────────────────────────────────────────────────────────────
    RowLayout {
        id: info
        // Centred in the part of the tile above the power menu (the tile fills its row)
        x:       Theme.padCard + 4
        y:       Math.max(Theme.padCard, (root.height - root.shownMenuHeight - height) / 2)
        width:   root.width - x - Theme.padCard
        spacing: 14

        // Round profile picture
        Item {
            Layout.preferredWidth:  64
            Layout.preferredHeight: 64

            Rectangle { id: pfpMask; anchors.fill: parent; radius: width / 2; visible: false }
            Image {
                anchors.fill:  parent
                fillMode:      Image.PreserveAspectCrop
                source:        Svc.AvatarState.avatarUrl
                mipmap:        true
                asynchronous:  true
                sourceSize:    Qt.size(256, 256)
                layer.enabled: root.visible
                layer.effect:  OpacityMask { maskSource: pfpMask }
            }
            Rectangle {
                anchors.fill: parent
                radius:       width / 2
                color:        "transparent"
                border.width: 1
                border.color: Theme.outline
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text:           Svc.Private.profileName
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 20
                font.weight:    700
                color:          Theme.fgMain
            }
            // Wraps instead of pushing the power button out of the tile
            Flow {
                Layout.fillWidth: true
                spacing: 6
                InfoChip { glyph: "󰣇"; text: Svc.SystemStats.osName + " · Hyprland" }
                InfoChip { glyph: "󰔟"; text: "up " + Svc.SystemStats.uptimeShort }
            }
        }

        // Power button
        Rectangle {
            Layout.alignment:       Qt.AlignVCenter
            Layout.preferredWidth:  30
            Layout.preferredHeight: 30
            radius: 15
            color:  pwrHover.hovered || root.expanded ? Theme.accentRed : Theme.bgItem
            scale:  pwrTap.pressed ? 0.92 : 1.0
            Behavior on color { ColorAnimation  { duration: 150 } }
            Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

            Text {
                anchors.centerIn: parent
                text:           "󰐥"
                font.family:    Theme.iconFont
                font.pixelSize: 15
                color:          pwrHover.hovered || root.expanded ? Theme.fgOnAccent : Theme.accentRed
            }
            HoverHandler { id: pwrHover; cursorShape: Qt.PointingHandCursor }
            TapHandler   { id: pwrTap; onTapped: root.expanded = !root.expanded }
        }
    }

    // ── POWER MENU ────────────────────────────────────────────────────────────
    Item {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: Theme.padCard }
        height: Math.max(0, root.shownMenuHeight - 10)
        clip:   true

        Loader {
            id:     menuLoader
            width:  parent.width
            // Built in the background when the Dashboard opens, so the first click
            // doesn't compile the menu in the middle of the unfold animation
            active:       true
            asynchronous: true
            sourceComponent: Component {
                Power.PowerMenuGrid {
                    onCloseRequested:  root.expanded = false
                    onActionRequested: (act, lbl) => {
                        root.expanded = false
                        root.powerAction(act)
                    }
                }
            }
        }
    }
}
