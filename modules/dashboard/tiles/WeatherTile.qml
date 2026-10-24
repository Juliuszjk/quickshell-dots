import QtQuick
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../shared" as Shared

// WeatherTile — current conditions from the Weather service: a large glyph, the
// temperature and the description with the felt temperature.

Shared.Tile {
    id: root

    readonly property var current: Svc.Weather.current

    implicitWidth:  row.implicitWidth + Theme.padCard * 4
    implicitHeight: row.implicitHeight + Theme.padCard * 3

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 16

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           root.current?.icon ?? "󰖐"
            font.family:    Theme.iconFont
            font.pixelSize: 52
            color:          Theme.accentBlue
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                text:           root.current ? root.current.temp + "°" : "--°"
                font.family:    Theme.textFont
                font.pixelSize: 32
                font.weight:    700
                color:          Theme.accent
            }
            Text {
                width:          Math.min(implicitWidth, 150)
                text:           root.current ? root.current.desc : "No data"
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMain
            }
            Text {
                visible:        !!root.current
                text:           "Feels " + (root.current?.feels ?? "") + "°"
                font.family:    Theme.textFont
                font.pixelSize: 11
                color:          Theme.fgMuted
            }
        }
    }
}
