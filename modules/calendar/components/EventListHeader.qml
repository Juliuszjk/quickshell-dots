import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root

    required property string selectedDate
    required property string searchQuery
    required property var engine

    property color fg: "#ffffff"
    property color accent: "#89b4fa"
    property color fgOnAccent: "#11111b"
    property color muted: "#a6adc8"
    property string fontText: "Inter"
    property string fontIcon: "JetBrainsMono Nerd Font"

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
                     : engine.formatDateLabel(root.selectedDate)
                font.family: root.fontText
                font.pixelSize: 18
                font.weight: 800
                color: root.fg
            }
            Label {
                visible: root.selectedDate !== "" || root.searchQuery !== ""
                text: {
                    const evts = root.searchQuery
                        ? engine.searchEvents(root.searchQuery)
                        : engine.eventsForDate(root.selectedDate)
                    return evts.length === 0 ? "No events"
                         : evts.length === 1 ? "1 event"
                         : evts.length + " events"
                }
                font.family: root.fontText
                font.pixelSize: 12
                color: root.muted
            }
        }

        Item { Layout.fillWidth: true }

        Rectangle {
            height: 34
            width: 34
            radius: 10
            color: hrMa.containsMouse
                   ? root.accent
                   : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.15)
            Behavior on color { ColorAnimation { duration: 120 } }

            Label {
                anchors.centerIn: parent
                text: "󰜉"
                font.family: root.fontIcon
                font.pixelSize: 16
                color: hrMa.containsMouse ? root.fgOnAccent : root.accent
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
                   ? root.accent
                   : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.15)
            Behavior on color { ColorAnimation { duration: 120 } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 6
                Label {
                    text: "󰐕"
                    font.family: root.fontIcon
                    font.pixelSize: 14
                    color: newMa.containsMouse ? root.fgOnAccent : root.accent
                }
                Label {
                    id: newLbl
                    text: "New Event"
                    font.family: root.fontText
                    font.pixelSize: 13
                    font.weight: 700
                    color: newMa.containsMouse ? root.fgOnAccent : root.accent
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
