import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../components/widgets"
import "../shared" as Shared

// MemoryCard — RAM usage on an open gauge with used / total below, after
// Caelestia's memory card (SystemStats).

Shared.Tile {
    id: root

    readonly property color accent: Theme.accentBlue

    implicitWidth:  layout.implicitWidth + Theme.padCard * 4
    implicitHeight: layout.implicitHeight + Theme.padCard * 2

    ColumnLayout {
        id: layout
        anchors.centerIn: parent
        spacing: 4

        RowLayout {
            spacing: 8
            Text {
                text:           "󰍛"
                font.family:    Theme.iconFont
                font.pixelSize: 18
                color:          root.accent
            }
            Text {
                text:           "Memory"
                font.family:    Theme.textFont
                font.pixelSize: 15
                font.weight:    600
                color:          Theme.fgMain
            }
        }

        CircularProgress {
            Layout.topMargin: 8
            Layout.alignment: Qt.AlignHCenter
            implicitSize: 112
            thickness:    8
            startAngle:   135
            sweepAngle:   270
            value:        Svc.SystemStats.ram / 100
            fgColour:     root.accent
            bgColour:     Qt.alpha(root.accent, 0.18)

            Column {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 4
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:           Svc.SystemStats.ram + "%"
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

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Svc.SystemStats.formatBytes(Svc.SystemStats.ramUsedKb * 1024)
                + " / " + Svc.SystemStats.formatBytes(Svc.SystemStats.ramTotalKb * 1024)
            font.family:    Theme.textFont
            font.pixelSize: 13
            color:          Theme.fgMain
        }
    }
}
