import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../components/widgets"
import "../media" as Media

// MediaTab — Caelestia's media page on Svc.Media: the cover with the cava
// visualiser, the track details and controls, and synced lyrics from lrclib.net
// with the player selector, over slowly drifting shapes. Cava runs and lyrics
// are fetched only while this tab is shown.

Item {
    id: root

    property bool active: true

    readonly property var player: Svc.Media.active

    implicitHeight: 330

    Binding {
        target:   Svc.Cava
        property: "running"
        value:    root.active && (root.player?.isPlaying ?? false)
    }

    // ── LYRICS ────────────────────────────────────────────────────────────────
    readonly property string trackKey: root.player ? root.player.trackArtist + "\u0001" + root.player.trackTitle : ""
    function updateLyrics() {
        if (!root.active) return
        if (root.player) Svc.Lyrics.setTrack(root.player.trackArtist, root.player.trackTitle, root.player.trackAlbum,
                                             root.player.lengthSupported ? root.player.length : 0)
        else Svc.Lyrics.clearTrack()
    }
    onTrackKeyChanged:     updateLyrics()
    onActiveChanged:       updateLyrics()
    Component.onCompleted: updateLyrics()

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusOuter
        color:  Theme.subtleFill
        clip:   true

        Media.BackgroundShapes { anchors.fill: parent }
    }

    RowLayout {
        anchors { fill: parent; margins: Theme.padCard + 4 }
        spacing: 24

        Media.CoverVisualiser {
            Layout.fillHeight:     true
            Layout.preferredWidth: 280
        }

        // Nothing playing
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            visible: !root.player
            spacing: 8

            ScallopShape {
                Layout.alignment: Qt.AlignHCenter
                implicitSize: 96
                lobes:  4
                color:  Qt.alpha(Theme.accent, 0.2)

                Text {
                    anchors.centerIn: parent
                    text:           "󰲸"
                    font.family:    Theme.iconFont
                    font.pixelSize: 40
                    color:          Theme.accent
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text:           "Nothing playing"
                font.family:    Theme.textFont
                font.pixelSize: 22
                font.weight:    600
                color:          Theme.fgMain
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text:           "Play something for it to show up here!"
                font.family:    Theme.textFont
                font.pixelSize: 14
                color:          Theme.fgMuted
            }
        }

        Media.Details {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            visible: !!root.player
        }

        Media.LyricsPanel {
            Layout.fillHeight:     true
            Layout.preferredWidth: 270
            visible: !!root.player
        }
    }
}
