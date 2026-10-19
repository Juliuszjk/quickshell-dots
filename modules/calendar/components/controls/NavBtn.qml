import QtQuick
import QtQuick.Controls
import "../../../../theme.js" as Theme

// NavBtn — small round icon button (month arrows, editor actions).

Rectangle {
    id: root

    property string icon: ""

    signal clicked()

    width: 28; height: 28; radius: 8
    color: ma.containsMouse
           ? Qt.alpha(Theme.fgMain, 0.08)
           : "transparent"
    Behavior on color { ColorAnimation { duration: 100 } }

    Label {
        anchors.centerIn: parent
        text: icon
        font.family: Theme.iconFont
        font.pixelSize: 14
        color: Theme.fgMain
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
