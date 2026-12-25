import QtQuick
import "../../../theme.js" as Theme

// HourGrid — hour labels and lines behind the week and day views; yOf() maps
// minutes of the day to a height. Events are placed inside it by the owner.

Item {
    id: root

    required property var range   // { from, to } in hours
    property real axisW: 0        // width of the hour labels
    property real padR:  0

    function yOf(minutes) {
        const from = range.from * 60, to = range.to * 60
        return 7 + (minutes - from) / (to - from) * (height - 14)
    }

    Repeater {
        model: root.range.to - root.range.from + 1

        Item {
            id: hourRow
            required property int index
            readonly property real lineY: root.yOf((root.range.from + index) * 60)

            Text {
                width: root.axisW - 8
                y:     hourRow.lineY - height / 2
                horizontalAlignment: Text.AlignRight
                text:           (root.range.from + hourRow.index) + ":00"
                font.family:    Theme.textFont
                font.pixelSize: 10
                font.weight:    500
                font.features:  { "tnum": 1 }
                color:          Theme.fgMuted
                opacity:        0.7
            }
            Rectangle {
                x:      root.axisW
                y:      hourRow.lineY
                width:  root.width - root.axisW - root.padR
                height: 1
                color:  Qt.alpha(Theme.border, 0.10)
            }
        }
    }
}
