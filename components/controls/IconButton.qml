import QtQuick
import "../../theme.js" as Theme

// IconButton — 40×40 icon button with a hover fill, for the corners of a pane.

Rectangle {
    id: root

    property string icon:         ""
    property color  iconColor:    Theme.fgMain
    property real   iconRotation: 0

    signal clicked()

    implicitWidth:  40
    implicitHeight: 40
    radius: 8
    color:  area.containsMouse ? Theme.bgItemHover : "transparent"

    Text {
        anchors.centerIn: parent
        text:           root.icon
        font.family:    Theme.iconFont
        font.pixelSize: 22
        color:          root.iconColor
        rotation:       root.iconRotation
        Behavior on rotation { NumberAnimation { duration: 200 } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
