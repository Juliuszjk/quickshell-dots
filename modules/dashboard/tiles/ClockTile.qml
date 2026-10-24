import QtQuick
import "../../../theme.js" as Theme
import "../shared" as Shared

// ClockTile — vertical clock (hours, dots, minutes) with the date below, after
// Caelestia's dashboard clock. Ticks only while visible.

Shared.Tile {
    id: root

    property date now: new Date()

    implicitWidth:  110
    implicitHeight: column.implicitHeight + Theme.padCard * 2

    Timer {
        interval:         1000
        running:          root.visible
        repeat:           true
        triggeredOnStart: true
        onTriggered:      root.now = new Date()
    }

    Column {
        id: column
        anchors.centerIn: parent
        spacing: -8

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           Qt.formatTime(root.now, "hh")
            font.family:    Theme.textFont
            font.pixelSize: 40
            font.weight:    600
            font.features:  { "tnum": 1 }
            color:          Theme.accentBlue
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           "•••"
            font.family:    Theme.textFont
            font.pixelSize: 30
            color:          Theme.accent
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           Qt.formatTime(root.now, "mm")
            font.family:    Theme.textFont
            font.pixelSize: 40
            font.weight:    600
            font.features:  { "tnum": 1 }
            color:          Theme.accentBlue
        }
        Item { width: 1; height: 14 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           Qt.formatDate(root.now, "ddd, d MMM")
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }
    }
}
