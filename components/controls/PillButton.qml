import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme

// PillButton — full-width pill with an icon and a label. Fills with the accent on hover.

Rectangle {
    id: root

    property string icon:  ""
    property string label: ""

    signal clicked()

    Layout.fillWidth: true
    implicitHeight:   36
    radius:           height / 2
    color:            mouse.containsMouse ? Theme.accent : Theme.bgItem
    scale:            mouse.pressed ? 0.97 : 1.0
    Behavior on color { ColorAnimation  { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    RowLayout {
        anchors.centerIn: parent
        spacing: 8

        Text {
            visible:        root.icon !== ""
            text:           root.icon
            color:          mouse.containsMouse ? Theme.fgOnAccent : Theme.fgMain
            font.family:    Theme.iconFont
            font.pixelSize: 15
        }

        Text {
            text:           root.label
            color:          mouse.containsMouse ? Theme.fgOnAccent : Theme.fgMain
            font.family:    Theme.textFont
            font.pixelSize: 13
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
