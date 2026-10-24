import QtQuick
import "../../../theme.js" as Theme

// Chip — a small pill choice in the Tools tab (scope, audio, device, duration);
// accent while `on`. Controlled: emits clicked(), the owner sets `on`.

Rectangle {
    id: root

    property string text:         ""
    property string icon:         ""
    property bool   on:           false
    property int    maxTextWidth: 170
    signal clicked()

    implicitWidth:  row.implicitWidth + 24
    implicitHeight: 30
    radius: height / 2
    color:  on ? Theme.accent : (mouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill)
    Behavior on color { ColorAnimation { duration: 140 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Text {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text:           root.icon
            font.family:    Theme.iconFont
            font.pixelSize: 13
            color:          root.on ? Theme.fgOnAccent : Theme.fgMain
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width:          Math.min(implicitWidth, root.maxTextWidth)
            text:           root.text
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.weight:    700
            color:          root.on ? Theme.fgOnAccent : Theme.fgMain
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
