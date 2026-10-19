import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../services" as Svc

// EventListHeader — day label and event count (or the search result count), with
// new-event and hard-refresh buttons.

Rectangle {
    id: root

    required property string selectedDate
    required property string searchQuery

    signal newEventRequested()
    signal hardRefreshRequested()

    height: 56
    color: "transparent"

    RowLayout {
        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
        spacing: 8

        ColumnLayout {
            spacing: 2
            Label {
                text: root.searchQuery ? "Search Results"
                     : Svc.CalendarService.formatDateLabel(root.selectedDate)
                font.family: Theme.textFont
                font.pixelSize: 18
                font.weight: 800
                color: Theme.fgMain
            }
            Label {
                visible: root.selectedDate !== "" || root.searchQuery !== ""
                text: {
                    const evts = root.searchQuery
                        ? Svc.CalendarService.searchEvents(root.searchQuery)
                        : Svc.CalendarService.eventsForDate(root.selectedDate)
                    return evts.length === 0 ? "No events"
                         : evts.length === 1 ? "1 event"
                         : evts.length + " events"
                }
                font.family: Theme.textFont
                font.pixelSize: 12
                color: Theme.fgMuted
            }
        }

        Item { Layout.fillWidth: true }

        Rectangle {
            height: 34
            width: 34
            radius: 10
            color: hrMa.containsMouse
                   ? Theme.accent
                   : Qt.alpha(Theme.accent, 0.15)
            Behavior on color { ColorAnimation { duration: 120 } }

            Label {
                anchors.centerIn: parent
                text: "󰜉"
                font.family: Theme.iconFont
                font.pixelSize: 16
                color: hrMa.containsMouse ? Theme.fgOnAccent : Theme.accent
            }
            MouseArea {
                id: hrMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.hardRefreshRequested()
            }
        }

        Rectangle {
            height: 34
            width: newLbl.implicitWidth + 32
            radius: 10
            color: newMa.containsMouse
                   ? Theme.accent
                   : Qt.alpha(Theme.accent, 0.15)
            Behavior on color { ColorAnimation { duration: 120 } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 6
                Label {
                    text: "󰐕"
                    font.family: Theme.iconFont
                    font.pixelSize: 14
                    color: newMa.containsMouse ? Theme.fgOnAccent : Theme.accent
                }
                Label {
                    id: newLbl
                    text: "New Event"
                    font.family: Theme.textFont
                    font.pixelSize: 13
                    font.weight: 700
                    color: newMa.containsMouse ? Theme.fgOnAccent : Theme.accent
                }
            }
            MouseArea {
                id: newMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.newEventRequested()
            }
        }
    }
}
