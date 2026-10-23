import QtQuick
import "../../../theme.js" as Theme

// MediaIconButton — round tonal button for the Media tab's controls, after
// Caelestia's IconButton: filled with the accent while `checked`, dimmed when
// `disabled`. A wide one (play / pause) becomes a pill.

Rectangle {
    id: root

    property string icon:     ""
    property bool   checked:  false
    property bool   disabled: false
    property int    iconSize: 20

    signal clicked()

    implicitWidth:  44
    implicitHeight: 44
    radius:  height / 2
    color:   root.checked ? Theme.accent
           : mouse.containsMouse ? Qt.alpha(Theme.accentBlue, 0.26) : Qt.alpha(Theme.accentBlue, 0.16)
    opacity: root.disabled ? 0.4 : 1
    scale:   mouse.pressed ? 0.94 : 1
    Behavior on color { ColorAnimation  { duration: 150 } }
    Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

    Text {
        anchors.centerIn: parent
        text:           root.icon
        font.family:    Theme.iconFont
        font.pixelSize: root.iconSize
        color:          root.checked ? Theme.fgOnAccent : Theme.fgMain
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled:      !root.disabled
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
