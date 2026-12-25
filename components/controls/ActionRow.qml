import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme

// ActionRow — full-width settings button: icon and label on the left, extra items
// (a Toggle) on the right. `on` marks a state with `tint`, `filled` paints it in
// the accent, `danger` makes it red.

Rectangle {
    id: root

    property string icon:   ""
    property string text:   ""
    property bool   on:     false
    property bool   filled: false
    property bool   danger: false
    property color  tint:   Theme.accent
    default property alias trailing: row.data

    signal clicked()

    readonly property color labelColor: danger ? (area.containsMouse ? Theme.bgCard : Theme.accentRed)
                                               : filled ? Theme.fgOnAccent : Theme.fgMain

    Layout.fillWidth: true
    implicitHeight: 45
    radius: 8
    color: filled ? Theme.accent
         : on     ? Theme.bgItem
         : area.containsMouse ? (danger ? Theme.accentRed : Theme.bgItemHover) : "transparent"
    border.width: 1
    border.color: danger ? Theme.accentRed : on ? tint : Theme.outline

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }

    RowLayout {
        id: row
        anchors { fill: parent; leftMargin: 15; rightMargin: 15 }
        spacing: 12

        Text {
            text:           root.icon
            font.family:    Theme.iconFont
            font.pixelSize: 18
            color:          root.on ? root.tint : root.labelColor
        }
        Text {
            Layout.fillWidth: true
            text:           root.text
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 16
            color:          root.labelColor
        }
    }
}
