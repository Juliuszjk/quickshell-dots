import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../shared" as Shared

// NetworkCard — download / upload graph with the current speeds and the totals
// since the shell started, after Caelestia's network card (SystemStats reads
// /proc/net/dev while the Performance tab is open).

Shared.Tile {
    id: root

    readonly property color downColour: Theme.accent
    readonly property color upColour:   Theme.accentBlue

    implicitWidth:  300
    implicitHeight: 220

    component StatRow: RowLayout {
        property string glyph:  ""
        property string label:  ""
        property string value:  ""
        property color  colour: Theme.fgMuted

        Layout.fillWidth: true
        spacing: 8

        Text {
            text:           parent.glyph
            font.family:    Theme.iconFont
            font.pixelSize: 16
            color:          parent.colour
        }
        Text {
            Layout.fillWidth: true
            text:           parent.label
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }
        Text {
            text:           parent.value
            font.family:    Theme.textFont
            font.pixelSize: 13
            font.weight:    500
            color:          parent.colour
        }
    }

    ColumnLayout {
        anchors { fill: parent; margins: Theme.padCard + 4; bottomMargin: Theme.padCard }
        spacing: 2

        RowLayout {
            spacing: 8
            Text {
                text:           "󰓢"
                font.family:    Theme.iconFont
                font.pixelSize: 18
                color:          Theme.accent
            }
            Text {
                text:           "Network"
                font.family:    Theme.textFont
                font.pixelSize: 15
                font.weight:    600
                color:          Theme.fgMain
            }
        }

        Item {
            Layout.fillWidth:    true
            Layout.fillHeight:   true
            Layout.topMargin:    8
            Layout.bottomMargin: 6

            Sparkline {
                anchors.fill:  parent
                line1:         Svc.SystemStats.netUpHistory
                line1Color:    root.upColour
                line2:         Svc.SystemStats.netDownHistory
                line2Color:    root.downColour
                historyLength: Svc.SystemStats.historyLength
            }

            Text {
                anchors.centerIn: parent
                visible:        Svc.SystemStats.netDownHistory.length < 2
                text:           "Collecting data…"
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
        }

        StatRow {
            glyph: "󰇚"; label: "Download"; colour: root.downColour
            value: Svc.SystemStats.formatBytes(Svc.SystemStats.netDown, true)
        }
        StatRow {
            glyph: "󰕒"; label: "Upload"; colour: root.upColour
            value: Svc.SystemStats.formatBytes(Svc.SystemStats.netUp, true)
        }
        StatRow {
            glyph: "󰋚"; label: "Total"
            value: "↓" + Svc.SystemStats.formatBytes(Svc.SystemStats.netDownTotal)
                 + " ↑" + Svc.SystemStats.formatBytes(Svc.SystemStats.netUpTotal)
        }
    }
}
