import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme

// LyricsHeader — stands in for the search field in the Media tab's lyrics
// mode: the track, where the lyrics come from, and the ways out (Esc, close).

Rectangle {
    id: root

    signal closeRequested()

    readonly property var player: Svc.Media.spotify

    implicitHeight: Theme.btnH
    radius:       Theme.radiusInner
    color:        Theme.subtleFill
    border.width: 1
    border.color: Theme.outline

    RowLayout {
        anchors { fill: parent; leftMargin: 16; rightMargin: 10 }
        spacing: 12

        Text {
            text:           "󰉾"
            font.family:    Theme.iconFont
            font.pixelSize: 20
            color:          Theme.accent
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text:           root.player?.trackTitle || "Nothing playing"
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 15
                font.weight:    600
                color:          Theme.fgMain
            }
            Text {
                Layout.fillWidth: true
                text: {
                    const src = Svc.Lyrics.synced ? "synced lyrics (lrclib.net)"
                              : Svc.Lyrics.hasLyrics ? "plain lyrics (lrclib.net)" : "lyrics from lrclib.net"
                    return root.player?.trackArtist ? root.player.trackArtist + " · " + src : src
                }
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
        }
        KeyHint { text: "Esc" }
        RoundButton {
            size:      36
            icon:      "󰅖"
            onClicked: root.closeRequested()
        }
    }
}
