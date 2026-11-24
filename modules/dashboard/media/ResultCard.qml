import QtQuick
import "../../../theme.js" as Theme

// ResultCard — an artist, album or playlist in the Media tab's search results:
// a 72 px cover (round for artists), the name and what it is.

Item {
    id: root

    property string name:  ""
    property string sub:   ""
    property string image: ""
    property string glyph: "󰝚"
    property bool   round: false

    signal clicked()

    implicitWidth:  84
    implicitHeight: column.implicitHeight

    Column {
        id: column
        width:   parent.width
        spacing: 5

        CoverArt {
            width:  72
            height: 72
            source: root.image
            glyph:  root.glyph
            round:  root.round
            scale:  mouse.containsMouse ? 1.04 : 1
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }
        Text {
            width:          parent.width
            text:           root.name
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.weight:    500
            color:          mouse.containsMouse ? Theme.accent : Theme.fgMain
        }
        Text {
            width:          parent.width
            text:           root.sub
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          Theme.fgMuted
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
