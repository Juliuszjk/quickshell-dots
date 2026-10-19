import QtQuick
import QtQuick.Controls

Rectangle {
    id: root

    property string icon: ""
    property color  fg:   "#ffffff"
    property string fontIcon: "JetBrainsMono Nerd Font"

    signal clicked()

    width: 28; height: 28; radius: 8
    color: ma.containsMouse
           ? Qt.rgba(fg.r, fg.g, fg.b, 0.08)
           : "transparent"
    Behavior on color { ColorAnimation { duration: 100 } }

    Label {
        anchors.centerIn: parent
        text: icon
        font.family: root.fontIcon
        font.pixelSize: 14
        color: root.fg
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
