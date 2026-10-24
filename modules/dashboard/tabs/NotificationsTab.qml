import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../notifications" as Notifs

// NotificationsTab — the notification history ("N3" from the mockups): one list,
// newest first, split only by day headers (Today / Yesterday / a date); on the
// right a fixed column with the counter, Do not disturb and the bulk actions. The
// tab grows with the list from the side column's height up to `maxHeight`, then
// the list scrolls. No grouping or filtering by app.

RowLayout {
    id: root

    property bool active: true
    property real maxHeight: 500   // the Dashboard tab's height; the list scrolls past it

    // As tall as the list, at least down to the side column's last button
    implicitHeight: Math.min(root.maxHeight, Math.max(side.implicitHeight, list.contentHeight))

    spacing: Theme.gapCard

    function dayLabel(ms) {
        const d = new Date(ms); d.setHours(0, 0, 0, 0)
        const today = new Date(); today.setHours(0, 0, 0, 0)
        const days  = Math.round((today - d) / 86400000)
        if (days === 0) return "Today"
        if (days === 1) return "Yesterday"
        return Qt.locale("en_GB").toString(d, "dddd, d MMMM")
    }

    // ── LIST ──────────────────────────────────────────────────────────────────
    Item {
        Layout.fillWidth:      true
        Layout.fillHeight:     true
        Layout.preferredWidth: 600

        ListView {
            id: list
            anchors.fill: parent
            clip:          true
            spacing:       6
            model:         Svc.NotificationService.historyModel
            boundsBehavior: Flickable.StopAtBounds

            delegate: Column {
                id: row
                required property var model
                required property int index

                // A header above the first entry of each day. During a remove
                // transition the index can point past the model, hence the ?.
                readonly property string day: root.dayLabel(model.timeMs)
                readonly property bool firstOfDay: index === 0
                    || root.dayLabel(Svc.NotificationService.historyModel.get(index - 1)?.timeMs) !== day

                width:   ListView.view.width
                spacing: 6

                // Motion lives in the delegate, not in ListView transitions: an
                // interrupted add/displaced transition left cards half transparent
                // or overlapping (a card's height changes when it gains the day
                // header). A new entry fades in; the rest glide to the y the view
                // gives them, which is always the current layout.
                NumberAnimation on opacity {
                    running:  Date.now() - row.model.timeMs < 1500
                    from: 0; to: 1; duration: 200
                }
                property bool settled: false
                Component.onCompleted: Qt.callLater(() => row.settled = true)
                Behavior on y {
                    enabled: row.settled
                    NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                }

                Text {
                    visible:            row.firstOfDay
                    topPadding:         row.index === 0 ? 2 : 10
                    bottomPadding:      2
                    leftPadding:        4
                    text:               row.day.toUpperCase()
                    font.family:        Theme.textFont
                    font.pixelSize:     11
                    font.weight:        600
                    font.letterSpacing: 1.1
                    color:              Theme.fgMuted
                }

                Notifs.NotificationCard {
                    width: parent.width
                    entry: row.model
                }
            }
        }

        // Thin scroll indicator, only when the list overflows
        Rectangle {
            anchors.right: parent.right
            width:   3
            radius:  2
            visible: list.contentHeight > list.height
            y:       list.visibleArea.yPosition * list.height
            height:  list.visibleArea.heightRatio * list.height
            color:   Theme.outlineHover
        }

        Column {
            anchors.centerIn: parent
            visible: list.count === 0
            spacing: 6

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text:           "󰂚"
                font.family:    Theme.iconFont
                font.pixelSize: 40
                color:          Theme.fgMuted
                opacity:        0.4
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text:           "No notifications"
                font.family:    Theme.textFont
                font.pixelSize: 14
                color:          Theme.fgMuted
            }
        }
    }

    // ── SIDE COLUMN ───────────────────────────────────────────────────────────
    Notifs.SideTiles {
        id: side
        Layout.fillWidth:      false
        Layout.preferredWidth: 280
        Layout.fillHeight:     true
    }
}
