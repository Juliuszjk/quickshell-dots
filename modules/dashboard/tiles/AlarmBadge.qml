import QtQuick
import "../../../theme.js" as Theme
import "../../../services" as Svc

// AlarmBadge — a bell and the time of the alarm that rings first (a snooze
// counts, with its own glyph), under the clock tile's date; hidden without one.

Row {
    id: root

    readonly property var alarm: Svc.Timers.nextAlarm
    readonly property bool snoozed: !!alarm && alarm.snoozeUntil > 0

    visible: alarm !== null
    spacing: 4

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text:           root.snoozed ? "󰒲" : "󰀠"
        font.family:    Theme.iconFont
        font.pixelSize: 13
        color:          Theme.accent
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: !root.alarm ? ""
            : root.snoozed ? Qt.formatTime(new Date(root.alarm.snoozeUntil), "HH:mm")
            : Svc.Timers.fmtClock(root.alarm.hour, root.alarm.minute)
        font.family:    Theme.textFont
        font.pixelSize: 12
        font.weight:    600
        font.features:  { "tnum": 1 }
        color:          Theme.accent
    }
}
