import QtQuick
import "../../../theme.js" as Theme

// ActionChip — a notification action as a small accent chip.

Rectangle {
    id: root

    property string text: ""
    signal clicked()

    implicitWidth:  Math.min(label.implicitWidth + 24, 150)
    implicitHeight: 28
    radius: height / 2
    color:  mouse.containsMouse ? Qt.alpha(Theme.accent, 0.28) : Qt.alpha(Theme.accent, 0.14)
    Behavior on color { ColorAnimation { duration: 100 } }

    scale: mouse.pressed ? 0.92 : 1.0
    Behavior on scale { SpringAnimation { spring: 6; damping: 0.4; mass: 0.4; epsilon: 0.005 } }

    Text {
        id: label
        anchors.centerIn: parent
        width:          Math.min(implicitWidth, root.width - 24)
        text:           root.text
        elide:          Text.ElideRight
        font.family:    Theme.textFont
        font.pixelSize: 12
        font.weight:    700
        color:          Theme.accent
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
