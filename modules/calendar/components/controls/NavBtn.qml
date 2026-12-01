import QtQuick
import QtQuick.Controls
import "../../../../theme.js" as Theme

// NavBtn — round icon button (week / month arrows, close buttons).

Rectangle {
    id: root

    property string icon: ""
    property color  tint: Theme.fgMain

    signal clicked()

    width: 34; height: 34; radius: 17
    color: ma.containsMouse
           ? Theme.subtleFillHover
           : "transparent"
    Behavior on color { ColorAnimation { duration: 100 } }

    Label {
        anchors.centerIn: parent
        text: root.icon
        font.family: Theme.iconFont
        font.pixelSize: 16
        color: root.tint
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
