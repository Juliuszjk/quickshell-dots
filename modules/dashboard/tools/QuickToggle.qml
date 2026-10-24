import QtQuick
import "../../../theme.js" as Theme

// QuickToggle — one switch tile of the Tools tab: glyph, label and a line of
// state; accent while `on`. Controlled: emits clicked().

Rectangle {
    id: root

    property string icon:  ""
    property string label: ""
    property string detail: ""
    property bool   on:    false
    signal clicked()

    implicitHeight: 60
    radius: Theme.radiusInner + 4
    color:  on ? Theme.accent : (mouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill)
    Behavior on color { ColorAnimation { duration: 160 } }

    scale: mouse.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

    Row {
        anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 10

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           root.icon
            font.family:    Theme.iconFont
            font.pixelSize: 19
            color:          root.on ? Theme.fgOnAccent : Theme.fgMain
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 30
            spacing: 1
            Text {
                width: parent.width
                text:           root.label
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 12
                font.weight:    800
                color:          root.on ? Theme.fgOnAccent : Theme.fgMain
            }
            Text {
                width: parent.width
                text:           root.detail
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 11
                color:          root.on ? Theme.fgOnAccent : Theme.fgMuted
                opacity:        0.85
            }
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
