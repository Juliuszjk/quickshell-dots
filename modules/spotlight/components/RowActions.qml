import QtQuick
import "../../../theme.js" as Theme

// RowActions — buttons beside the selected Spotlight row ("Pin" and "Rename" for a
// Claude conversation). The picked one unfolds its label; Content runs it.

Row {
    id: root

    property var actions: []   // [{ icon, label }]
    property int picked:  -1   // index of the picked button, -1 = the row itself

    signal hovered(int button)     // -1 when the pointer leaves
    signal triggered(int button)

    spacing: 6

    Repeater {
        model: root.actions

        Rectangle {
            id: button

            required property var modelData
            required property int index
            readonly property bool isPicked: index === root.picked

            width:  isPicked ? label.x + label.implicitWidth + 16 : height
            height: root.height
            radius: Theme.radiusInner
            color:  isPicked ? Theme.accent : Theme.hoverSpotlight
            clip:   true

            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            Text {
                x: (button.height - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                text:           button.modelData.icon
                font.family:    Theme.iconFont
                font.pixelSize: 20
                color:          button.isPicked ? Theme.fgOnAccent : Theme.fgMuted
            }

            Text {
                id: label
                x: 44
                anchors.verticalCenter: parent.verticalCenter
                visible:        button.isPicked
                text:           button.modelData.label
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    700
                color:          Theme.fgOnAccent
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.hovered(button.index)
                onExited:  root.hovered(-1)
                onClicked: root.triggered(button.index)
            }
        }
    }
}
