import QtQuick
import "../../../theme.js" as Theme

// RoundButton — round glyph button of the Media tab: a subtle fill, or the
// accent with `filled` (play). Squishes on press.

Rectangle {
    id: root

    property string icon:     ""
    property int    size:     36
    property int    iconSize: 18
    property bool   filled:   false

    signal clicked()

    implicitWidth:  size
    implicitHeight: size
    radius: size / 2
    color:  root.filled ? (mouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent)
          : mouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill
    scale:  mouse.pressed ? 0.92 : 1
    Behavior on color { ColorAnimation  { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

    Text {
        anchors.centerIn: parent
        text:           root.icon
        font.family:    Theme.iconFont
        font.pixelSize: root.iconSize
        color:          root.filled ? Theme.fgOnAccent : Theme.fgMain
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
