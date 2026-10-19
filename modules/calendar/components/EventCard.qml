import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root

    required property var modelData
    required property string searchQuery

    property color fg: "#ffffff"
    property color accent: "#89b4fa"
    property color muted: "#a6adc8"
    property color bgAlt: "#313244"
    property color borderColor: "#45475a"
    property color red: "#f38ba8"
    property string fontText: "Inter"
    property string fontIcon: "JetBrainsMono Nerd Font"

    signal editRequested(var event)
    signal deleteRequested(var event)

    readonly property var evt: root.modelData

    width: ListView.view ? ListView.view.width - 40 : implicitWidth
    height: evtRow.implicitHeight + 16
    visible: evt !== undefined && evt !== null
    radius: 12
    color: bgAlt
    border.width: 1
    border.color: borderColor

    Rectangle {
        x: 0; y: 6; width: 3
        height: parent.height - 12
        radius: 2
        color: root.accent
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
                    font.family: root.fontText
                    font.pixelSize: 12
                    color: root.accent
                    font.weight: 700
                }
                Label {
                    visible: evt && evt.calendar !== ""
                    text: "· " + evt.calendar
                    font.family: root.fontText
                    font.pixelSize: 12
                    color: root.muted
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
            Label {
                visible: evt && evt.allDay
                text: "All day"
                    + (root.searchQuery ? " (" + evt.startDate + ")" : "")
                    + (evt.calendar !== "" ? " · " + evt.calendar : "")
                font.family: root.fontText
                font.pixelSize: 12
                color: root.muted
            }
            Label {
                text: evt ? evt.title : ""
                font.family: root.fontText
                font.pixelSize: 14
                font.weight: 700
                color: root.fg
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            RowLayout {
                spacing: 4
                visible: evt && (evt.location || "") !== ""
                Label {
                    text: "󰍎"
                    font.family: root.fontIcon
                    font.pixelSize: 10
                    color: root.muted
                }
                Label {
                    text: evt ? evt.location : ""
                    font.family: root.fontText
                    font.pixelSize: 11
                    color: root.muted
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }

        Rectangle {
            width: 26; height: 26; radius: 7
            Layout.alignment: Qt.AlignVCenter
            color: editMa.containsMouse
                   ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.2)
                   : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.07)
            Behavior on color { ColorAnimation { duration: 100 } }
            Label {
                anchors.centerIn: parent
                text: "󰏫"
                font.family: root.fontIcon
                font.pixelSize: 12
                color: root.accent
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
            width: 26; height: 26; radius: 7
            Layout.alignment: Qt.AlignVCenter
            color: delBtnMa.containsMouse
                   ? Qt.rgba(root.red.r, root.red.g, root.red.b, 0.2)
                   : Qt.rgba(root.red.r, root.red.g, root.red.b, 0.07)
            Behavior on color { ColorAnimation { duration: 100 } }
            Label {
                anchors.centerIn: parent
                text: "󰅖"
                font.family: root.fontIcon
                font.pixelSize: 12
                color: root.red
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
