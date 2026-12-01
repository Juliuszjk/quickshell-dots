import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme

// FilterChip — on/off chip with a checkbox (the window's "Classes" layer filter);
// controlled: emits toggled(), the owner flips `checked`.

Rectangle {
    id: root

    property string label:   ""
    property bool   checked: true
    property color  tint:    Theme.accentBlue

    signal toggled()

    implicitWidth:  row.implicitWidth + 22
    implicitHeight: 32
    radius:         height / 2
    color: root.checked ? Qt.alpha(root.tint, ma.containsMouse ? 0.24 : 0.16)
                        : (ma.containsMouse ? Theme.subtleFillHover : Theme.subtleFill)
    border.width: root.checked ? 0 : 1
    border.color: Theme.outline
    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Rectangle {
            Layout.preferredWidth:  14
            Layout.preferredHeight: 14
            radius:       4
            color:        root.checked ? root.tint : "transparent"
            border.width: root.checked ? 0 : 1.5
            border.color: Theme.fgMuted

            Text {
                anchors.centerIn: parent
                visible:        root.checked
                text:           "󰄬"
                font.family:    Theme.iconFont
                font.pixelSize: 11
                color:          Theme.fgOnAccent
            }
        }
        Text {
            text:           root.label
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.weight:    600
            color:          root.checked ? Theme.fgMain : Theme.fgMuted
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.toggled()
    }
}
