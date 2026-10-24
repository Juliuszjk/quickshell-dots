import QtQuick
import "../../../theme.js" as Theme
import "../../../utils"

// OsdCard — rounded OSD card background with a soft coloured glow.

Item {
    id: root

    required property var sizing
    required property var opacities
    required property var timingAnim
    required property color glowColor

    default property alias content: innerContent.data

    Rectangle {
        anchors.fill: parent
        radius:       Theme.radiusOuter
        color:        Colors.bg
        border.width: 1
        border.color: Theme.border

        Rectangle {
            anchors { fill: parent; margins: root.sizing.glowInset }
            radius: Theme.radiusOuter - root.sizing.glowInset
            color:  root.glowColor
            Behavior on color { ColorAnimation { duration: root.timingAnim.colorFast } }
        }
    }

    Item {
        id: innerContent
        anchors.fill: parent
    }
}
