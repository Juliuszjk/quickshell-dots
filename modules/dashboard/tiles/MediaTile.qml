import QtQuick
import QtQuick.Layouts
import Quickshell
import Qt5Compat.GraphicalEffects
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../components/media" as MediaUi

// MediaTile — the Dashboard's media column (Spotify, see Svc.Media): round cover,
// title and artist, seek bar and playback buttons, after Caelestia's dashboard
// media block. Clicking the cover focuses Spotify, the heart likes the track
// (SpotifyLike); Space toggles playback while the pointer is over the tile.

Tile {
    id: root

    readonly property var    player:   Svc.Media.spotify
    readonly property bool   hasPlayer: root.player !== null
    readonly property bool   hovered:  tileHover.hovered
    readonly property string artUrl:   root.player?.trackArtUrl || ""
    property string lastArtUrl: ""

    readonly property real lenSec: root.player?.lengthSupported ? root.player.length : 0
    readonly property real posSec: root.player ? Math.max(0, Math.min(root.lenSec || Infinity, root.player.position)) : 0

    signal closeRequested()

    function togglePlaying() { playBtn.togglePlaying() }

    // Keep the last cover while the next one loads, so it doesn't blink
    onArtUrlChanged: if (root.artUrl.length > 0) root.lastArtUrl = root.artUrl

    implicitWidth:  220
    implicitHeight: column.implicitHeight + Theme.padCard * 2

    HoverHandler { id: tileHover }

    // Like (Spotify Web API) in the tile's top-right corner, above the cover
    MediaUi.LikeButton {
        anchors { top: parent.top; right: parent.right; margins: Theme.padCard }
        size: 34
        z:    1
    }

    ColumnLayout {
        id: column
        anchors.centerIn: parent
        width:   parent.width - Theme.padCard * 2
        spacing: 10

        // ── COVER ─────────────────────────────────────────────────────────────
        Item {
            Layout.alignment:       Qt.AlignHCenter
            Layout.preferredWidth:  150
            Layout.preferredHeight: 150

            Rectangle {
                id: coverMask
                anchors.fill: parent
                radius:  width / 2
                visible: false
            }
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color:  Theme.bgItem

                Text {
                    anchors.centerIn: parent
                    visible:        cover.status !== Image.Ready
                    text:           "󰝚" // music note
                    font.family:    Theme.iconFont
                    font.pixelSize: 48
                    color:          Theme.fgMuted
                }
            }
            Image {
                id: cover
                anchors.fill:  parent
                source:        root.lastArtUrl
                fillMode:      Image.PreserveAspectCrop
                asynchronous:  true
                sourceSize:    Qt.size(300, 300)
                visible:       status === Image.Ready
                layer.enabled: root.visible
                layer.effect:  OpacityMask { maskSource: coverMask }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape:  Qt.PointingHandCursor
                onClicked: {
                    Quickshell.execDetached(["bash", "-lc", "pgrep -x spotify >/dev/null && hyprctl dispatch \"hl.dsp.focus({ window = 'class:Spotify' })\""])
                    root.closeRequested()
                }
            }
        }

        // ── TITLE ─────────────────────────────────────────────────────────────
        Text {
            Layout.fillWidth:    true
            horizontalAlignment: Text.AlignHCenter
            text:           root.player?.trackTitle || "Nothing playing"
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 15
            font.weight:    600
            color:          Theme.fgMain
        }
        Text {
            Layout.fillWidth:    true
            Layout.topMargin:    -6
            horizontalAlignment: Text.AlignHCenter
            text:           root.player?.trackArtist || "Spotify"
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }

        // ── SEEK ──────────────────────────────────────────────────────────────
        MediaUi.SeekBar {
            Layout.fillWidth:       true
            Layout.preferredHeight: 20
            visible:  root.hasPlayer
            player:   root.player
            length:   root.lenSec
            position: root.posSec
            playing:  playBtn.uiPlaying
            color:    Theme.accent
        }

        // ── BUTTONS ───────────────────────────────────────────────────────────
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 14
            opacity: root.hasPlayer ? 1 : 0.4

            Lib.MediaButton {
                icon: "󰒮"; size: 30; tint: Theme.fgMain
                onClicked: if (root.player?.canGoPrevious) root.player.previous()
            }
            MediaUi.PlayButton {
                id: playBtn
                Layout.preferredWidth:  46
                Layout.preferredHeight: 46
                player:    root.player
                tint:      Theme.accent
                iconColor: Theme.fgMain
            }
            Lib.MediaButton {
                icon: "󰒭"; size: 30; tint: Theme.fgMain
                onClicked: if (root.player?.canGoNext) root.player.next()
            }
        }
    }
}
