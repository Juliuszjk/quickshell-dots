import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../components/widgets"
import "../shared" as Shared

// StorageCard — root filesystem usage on an open gauge with used / total next to
// it, after Caelestia's storage card (SystemStats, df every 30 s). Caelestia's
// disk picker is left out: this machine has one disk.

Shared.Tile {
    id: root

    readonly property color accent: Theme.accent
    readonly property real  perc:   Svc.SystemStats.diskTotal > 0 ? Svc.SystemStats.diskUsed / Svc.SystemStats.diskTotal : 0

    implicitWidth:  layout.implicitWidth + Theme.padCard * 4
    implicitHeight: layout.implicitHeight + Theme.padCard * 2

    ColumnLayout {
        id: layout
        anchors.centerIn: parent
        spacing: 12

        CircularProgress {
            Layout.alignment: Qt.AlignHCenter
            implicitSize: 112
            thickness:    8
            startAngle:   135
            sweepAngle:   270
            value:        root.perc
            fgColour:     root.accent
            bgColour:     Qt.alpha(root.accent, 0.18)

            Column {
                anchors.centerIn: parent
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:           "󰋊"
                    font.family:    Theme.iconFont
                    font.pixelSize: 18
                    color:          root.accent
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:           Math.round(root.perc * 100) + "%"
                    font.family:    Theme.textFont
                    font.pixelSize: 22
                    font.weight:    700
                    color:          root.accent
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:           "Used"
                    font.family:    Theme.textFont
                    font.pixelSize: 12
                    color:          Theme.fgMuted
                }
            }
        }

        Column {
            Layout.alignment: Qt.AlignHCenter
            spacing: 2
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text:           "Storage"
                font.family:    Theme.textFont
                font.pixelSize: 15
                font.weight:    600
                color:          Theme.fgMain
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Svc.SystemStats.diskTotal > 0
                    ? Svc.SystemStats.formatBytes(Svc.SystemStats.diskUsed) + " / " + Svc.SystemStats.formatBytes(Svc.SystemStats.diskTotal)
                    : "…"
                font.family:    Theme.textFont
                font.pixelSize: 13
                color:          root.accent
            }
        }
    }
}
