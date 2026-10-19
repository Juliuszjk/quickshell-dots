import QtQuick
import "../../../theme.js" as Theme

// OsdCard — rounded OSD card background with a soft coloured glow.

Item {
    id: root

    required property var sizing
    required property var opacities
    required property var timingAnim
    required property color glowColor

    default property alias content: innerContent.data

    Rectangle {
        anchors.centerIn: parent
        width:        parent.width  + root.sizing.shadowInset
        height:       parent.height + root.sizing.shadowInset
        radius:       Theme.radiusOuter + root.sizing.shadowInset / 2
        color:        "transparent"
        border.width: root.sizing.shadowBorder
        border.color: Qt.rgba(0, 0, 0, root.opacities.shadowAlpha)
        opacity:      root.opacities.shadow
    }

    Rectangle {
        anchors.fill: parent
        radius:       Theme.radiusOuter
        color:        Qt.alpha(Theme.bgCard, root.opacities.cardBg)
        border.width: 1
        border.color: Theme.outline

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
