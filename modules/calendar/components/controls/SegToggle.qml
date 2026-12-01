import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme

// SegToggle — small segmented choice on a pill track (Week / Month); controlled:
// emits picked(value), the owner sets `current`.

Rectangle {
    id: root

    property var    options: []   // [{ label, value }]
    property string current: ""

    signal picked(string value)

    implicitWidth:  row.implicitWidth + 6
    implicitHeight: 32
    radius:         height / 2
    color:          Theme.subtleFill
    border.width:   1
    border.color:   Theme.outline

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: root.options

            Rectangle {
                id: seg
                required property var modelData
                readonly property bool on: root.current === modelData.value

                implicitWidth:  segLbl.implicitWidth + 22
                implicitHeight: root.height - 6
                radius:         height / 2
                color: on ? Theme.accent : (segMa.containsMouse ? Theme.subtleFillHover : "transparent")
                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    id: segLbl
                    anchors.centerIn: parent
                    text:           seg.modelData.label
                    font.family:    Theme.textFont
                    font.pixelSize: 12
                    font.weight:    600
                    color:          seg.on ? Theme.fgOnAccent : Theme.fgMuted
                }
                MouseArea {
                    id: segMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked:    root.picked(seg.modelData.value)
                }
            }
        }
    }
}
