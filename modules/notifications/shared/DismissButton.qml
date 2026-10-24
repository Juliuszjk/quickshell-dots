import QtQuick
import "../../../theme.js" as Theme

// DismissButton — the round × in a popup's corner.

Rectangle {
    id: root

    signal clicked()

    width:  24
    height: 24
    radius: 12
    color:  mouse.containsMouse ? Theme.subtleFillHover : "transparent"
    Behavior on color { ColorAnimation { duration: 100 } }

    Text {
        anchors.centerIn: parent
        text:           "󰅖"
        font.family:    Theme.iconFont
        font.pixelSize: 12
        color:          Theme.fgMuted
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
