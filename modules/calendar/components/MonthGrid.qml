import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "./controls" as Controls
import "../../../utils"
import "../../../theme.js" as Theme
import "../../../components/widgets"
import "../../../services" as Svc

// MonthGrid — the calendar menu's month view: month header with arrows and a
// DayGrid with event dots; arrow keys move the selected day.

Rectangle {
    id: root

    required property var viewMonth
    required property string selectedDate

    signal prevMonth()
    signal nextMonth()
    signal dateSelected(string dateStr)
    signal moveSelection(int deltaDays)

    color: "transparent"

    ColumnLayout {
        anchors { fill: parent; margins: 20 }
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Controls.NavBtn {
                icon: "󰅁"
                onClicked: root.prevMonth()
            }
            Label {
                text: Dates.monthLabel(root.viewMonth)
                font.family: Theme.textFont
                font.pixelSize: 16
                font.weight: 800
                color: Theme.fgMain
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
            }
            Controls.NavBtn {
                icon: "󰅂"
                onClicked: root.nextMonth()
            }
        }

        DayGrid {
            id: monthGrid
            Layout.fillWidth: true
            viewMonth:    root.viewMonth
            selectedDate: root.selectedDate
            hasEvents:    dateStr => Svc.CalendarService.eventsForDate(dateStr).length > 0
            onDateClicked:   dateStr => root.dateSelected(dateStr)
            onMoveSelection: delta => root.moveSelection(delta)
        }

        Item { Layout.fillHeight: true }
    }

    function forceActiveFocus() { monthGrid.forceActiveFocus() }
}
