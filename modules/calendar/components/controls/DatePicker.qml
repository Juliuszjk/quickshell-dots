import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../utils"

// DatePicker — compact month grid for the event editor. Follows dateStr while
// it is a valid date; emits picked(dateStr) when a day is clicked.

ColumnLayout {
    id: root

    property string dateStr: ""

    signal picked(string dateStr)

    property var viewMonth: _monthOf(_isValid(dateStr) ? dateStr : Dates.todayStr())
    readonly property int firstOffset: Dates.firstWeekday(viewMonth)

    // Round-tripping rejects rolled-over dates like 2026-02-31
    function _isValid(s) {
        if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) return false
        const d = Dates.parseDateStr(s)
        return Dates.cellDate(d.getFullYear(), d.getMonth(), d.getDate()) === s
    }

    function _monthOf(s) {
        const d = Dates.parseDateStr(s)
        return new Date(d.getFullYear(), d.getMonth(), 1)
    }

    function _step(delta) {
        viewMonth = new Date(viewMonth.getFullYear(), viewMonth.getMonth() + delta, 1)
    }

    onDateStrChanged: if (_isValid(dateStr)) viewMonth = _monthOf(dateStr)

    spacing: 4

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            text:           Dates.monthLabel(root.viewMonth)
            font.family:    Theme.textFont
            font.pixelSize: 14
            font.weight:    600
            color:          Theme.fgMain
        }
        NavBtn { icon: "󰅁"; onClicked: root._step(-1) }
        NavBtn { icon: "󰅂"; onClicked: root._step(1) }
    }

    GridLayout {
        Layout.fillWidth: true
        columns:       7
        rowSpacing:    0
        columnSpacing: 0

        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Text {
                required property string modelData
                Layout.fillWidth:       true
                Layout.preferredHeight: 18
                horizontalAlignment: Text.AlignHCenter
                text:           modelData
                font.family:    Theme.textFont
                font.pixelSize: 11
                color:          Theme.fgMuted
                opacity:        0.7
            }
        }

        Repeater {
            model: 42

            Item {
                id: cell
                required property int index

                readonly property var    date:    new Date(root.viewMonth.getFullYear(), root.viewMonth.getMonth(), index - root.firstOffset + 1)
                readonly property bool   inMonth: date.getMonth() === root.viewMonth.getMonth()
                readonly property string cellStr: Dates.cellDate(date.getFullYear(), date.getMonth(), date.getDate())
                readonly property bool   isSel:   cellStr === root.dateStr
                readonly property bool   isToday: cellStr === Dates.todayStr()

                Layout.fillWidth:       true
                Layout.preferredHeight: 34

                Rectangle {
                    anchors.centerIn: parent
                    width: 32; height: 32; radius: 16
                    color: cell.isSel ? Theme.accent
                         : ma.containsMouse ? Theme.subtleFillHover : "transparent"
                    border.width: cell.isToday && !cell.isSel ? 1 : 0
                    border.color: Qt.alpha(Theme.accent, 0.6)
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text:           cell.date.getDate()
                        font.family:    Theme.textFont
                        font.pixelSize: 13
                        font.weight:    cell.isSel ? 700 : 400
                        font.features:  { "tnum": 1 }
                        color: cell.isSel   ? Theme.fgOnAccent
                             : cell.inMonth ? Theme.fgMain : Qt.alpha(Theme.fgMain, 0.3)
                    }
                }

                // A MouseArea, not a TapHandler: the editor's click-swallowing
                // MouseArea below would steal a handler's passive grab
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked:    root.picked(cell.cellStr)
                }
            }
        }
    }
}
