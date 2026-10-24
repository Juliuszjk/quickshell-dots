import QtQuick
import QtQuick.Layouts
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../shared" as Shared

// SideTiles — the fixed right column of the Notifications tab (mockup N3): the
// counter, the Do-not-disturb tile and the "Mark all read" / "Clear all" buttons.

ColumnLayout {
    id: root

    readonly property int total:  Svc.NotificationService.historyModel.count
    readonly property int unread: Svc.NotificationService.unreadCount

    spacing: 6

    // ── COUNTER ───────────────────────────────────────────────────────────────
    Shared.Tile {
        Layout.fillWidth:       true
        Layout.preferredHeight: counter.implicitHeight + Theme.padCard * 2
        radius: Theme.radiusInner

        ColumnLayout {
            id: counter
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.padCard }
            spacing: 2

            Text {
                text:           root.total
                font.family:    Theme.textFont
                font.pixelSize: 30
                font.weight:    700
                color:          Theme.fgMain
            }
            Text {
                Layout.fillWidth: true
                text: (root.total === 1 ? "notification" : "notifications")
                    + (root.unread > 0 ? ", " + root.unread + " unread" : ", all read")
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
        }
    }

    // ── DO NOT DISTURB ────────────────────────────────────────────────────────
    Shared.Tile {
        Layout.fillWidth:       true
        Layout.preferredHeight: dnd.implicitHeight + Theme.padCard * 2
        radius: Theme.radiusInner
        color:  dndArea.containsMouse ? Theme.subtleFillHover : Theme.subtleFill
        Behavior on color { ColorAnimation { duration: 150 } }

        RowLayout {
            id: dnd
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.padCard }
            spacing: 10

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text:           "Do not disturb"
                    font.family:    Theme.textFont
                    font.pixelSize: 13
                    font.weight:    700
                    color:          Theme.fgMain
                }
                Text {
                    Layout.fillWidth: true
                    text:           Svc.NotificationService.dnd ? "Popups muted, critical ones still show" : "Popups on"
                    elide:          Text.ElideRight
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                    color:          Theme.fgMuted
                }
            }
            Lib.Toggle { checked: Svc.NotificationService.dnd }
        }

        // Above the switch, so a click anywhere toggles exactly once
        MouseArea {
            id: dndArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    Svc.NotificationService.dnd = !Svc.NotificationService.dnd
        }
    }

    // ── ACTIONS ───────────────────────────────────────────────────────────────
    Lib.PillButton {
        implicitHeight: 40
        icon:      "󰄹"
        label:     "Mark all read"
        enabled:   root.unread > 0
        opacity:   enabled ? 1 : 0.5
        onClicked: Svc.NotificationService.markAllRead()
    }
    Lib.PillButton {
        implicitHeight: 40
        icon:      "󰎟"
        label:     "Clear all"
        enabled:   root.total > 0
        opacity:   enabled ? 1 : 0.5
        onClicked: Svc.NotificationService.clearHistory()
    }

    Item { Layout.fillHeight: true }
}
