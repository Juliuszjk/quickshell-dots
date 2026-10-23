import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme

// LyricsPanel — the Media tab's right column, after Caelestia's: a "Lyrics"
// header with where they came from, the scrolling lyrics and the player selector.

ColumnLayout {
    id: root

    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text:           "󰎈"
            font.family:    Theme.iconFont
            font.pixelSize: 18
            color:          Theme.fgMain
        }
        Text {
            Layout.fillWidth: true
            text:           "Lyrics"
            font.family:    Theme.textFont
            font.pixelSize: 15
            font.weight:    600
            color:          Theme.fgMain
        }
        Text {
            visible:        Svc.Lyrics.hasLyrics
            text:           "LRCLIB · " + (Svc.Lyrics.synced ? "synced" : "plain")
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          Theme.fgMuted
        }
    }

    LyricList {
        Layout.fillWidth:  true
        Layout.fillHeight: true
    }

    PlayerSelector {
        Layout.alignment:      Qt.AlignHCenter
        Layout.preferredWidth: Math.min(root.width, 220)
        z: 1
    }
}
