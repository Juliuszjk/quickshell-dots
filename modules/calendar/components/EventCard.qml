import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../theme.js" as Theme

// EventCard — one event in the calendar list: time, title, location and calendar
// (plus the date in search results), with edit and delete buttons.

Rectangle {
    id: root

    required property var modelData
    required property string searchQuery

    signal editRequested(var event)
    signal deleteRequested(var event)

    readonly property var evt: root.modelData

    width: ListView.view ? ListView.view.width - 40 : implicitWidth
    height: evtRow.implicitHeight + 16
    visible: evt !== undefined && evt !== null
    radius: 12
    color: Theme.bgItem
    border.width: 1
    border.color: Theme.border

    Rectangle {
        x: 0; y: 6; width: 3
        height: parent.height - 12
        radius: 2
        color: Theme.accent
    }

    RowLayout {
        id: evtRow
        anchors { fill: parent; leftMargin: 16; rightMargin: 10; topMargin: 8; bottomMargin: 8 }
        spacing: 8

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                spacing: 6
                visible: evt && !evt.allDay
                Label {
                    text: evt.startTime + " – " + evt.endTime
                        + (root.searchQuery ? " (" + evt.startDate + ")" : "")
                    font.family: Theme.textFont
                    font.pixelSize: 12
                    color: Theme.accent
                    font.weight: 700
                }
                Label {
                    visible: evt && evt.calendar !== ""
                    text: "· " + evt.calendar
                    font.family: Theme.textFont
                    font.pixelSize: 12
                    color: Theme.fgMuted
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
            Label {
                visible: evt && evt.allDay
                text: "All day"
                    + (root.searchQuery ? " (" + evt.startDate + ")" : "")
                    + (evt.calendar !== "" ? " · " + evt.calendar : "")
                font.family: Theme.textFont
                font.pixelSize: 12
                color: Theme.fgMuted
            }
            Label {
                text: evt ? evt.title : ""
                font.family: Theme.textFont
                font.pixelSize: 14
                font.weight: 700
                color: Theme.fgMain
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            RowLayout {
                spacing: 4
                visible: evt && (evt.location || "") !== ""
                Label {
                    text: "󰍎"
                    font.family: Theme.iconFont
                    font.pixelSize: 10
                    color: Theme.fgMuted
                }
                Label {
                    text: evt ? evt.location : ""
                    font.family: Theme.textFont
                    font.pixelSize: 11
                    color: Theme.fgMuted
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }

        Rectangle {
            visible: evt && evt.writable !== false
            width: 26; height: 26; radius: 7
            Layout.alignment: Qt.AlignVCenter
            color: editMa.containsMouse
                   ? Qt.alpha(Theme.accent, 0.2)
                   : Qt.alpha(Theme.accent, 0.07)
            Behavior on color { ColorAnimation { duration: 100 } }
            Label {
                anchors.centerIn: parent
                text: "󰏫"
                font.family: Theme.iconFont
                font.pixelSize: 12
                color: Theme.accent
            }
            MouseArea {
                id: editMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.editRequested(evt)
            }
        }

        Rectangle {
            visible: evt && evt.writable !== false
            width: 26; height: 26; radius: 7
            Layout.alignment: Qt.AlignVCenter
            color: delBtnMa.containsMouse
                   ? Qt.alpha(Theme.accentRed, 0.2)
                   : Qt.alpha(Theme.accentRed, 0.07)
            Behavior on color { ColorAnimation { duration: 100 } }
            Label {
                anchors.centerIn: parent
                text: "󰅖"
                font.family: Theme.iconFont
                font.pixelSize: 12
                color: Theme.accentRed
            }
            MouseArea {
                id: delBtnMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.deleteRequested(evt)
            }
        }
    }
}
