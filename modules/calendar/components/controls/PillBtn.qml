import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme

// PillBtn — 34 px pill with an optional glyph: ghost (subtle fill, outline) or
// primary (accent fill). Used by the calendar window header and detail panel.

Rectangle {
    id: root

    property string icon:    ""
    property string label:   ""
    property bool   primary: false
    property color  tint:    primary ? Theme.fgOnAccent : Theme.fgMain

    signal clicked()

    implicitWidth:  row.implicitWidth + 28
    implicitHeight: 34
    radius:         height / 2
    color: primary ? (ma.containsMouse ? Qt.darker(Theme.accent, 1.1) : Theme.accent)
                   : (ma.containsMouse ? Theme.subtleFillHover : Theme.subtleFill)
    border.width: primary ? 0 : 1
    border.color: Theme.outline
    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Text {
            visible:        root.icon !== ""
            text:           root.icon
            font.family:    Theme.iconFont
            font.pixelSize: 14
            color:          root.tint
        }
        Text {
            text:           root.label
            font.family:    Theme.textFont
            font.pixelSize: 13
            font.weight:    600
            color:          root.tint
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
