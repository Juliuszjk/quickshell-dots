import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../components/media" as MediaUi

// Details — the Media tab's middle column, after Caelestia's: title, artist and
// album (with the Spotify heart), the wavy seek bar between the position and the
// length, and shuffle / previous / play-pause / next / repeat.

ColumnLayout {
    id: root

    readonly property MprisPlayer player: Svc.Media.active
    readonly property real length:   root.player?.lengthSupported ? root.player.length : 0
    readonly property bool unknownLength: root.length <= 0 || root.length > 2147483647

    function timeStr(secs) {
        if (!(secs >= 0)) return "--:--"
        const h = Math.floor(secs / 3600)
        const m = Math.floor(secs % 3600 / 60)
        const s = String(Math.floor(secs % 60)).padStart(2, "0")
        return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + s : m + ":" + s
    }

    spacing: 2

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Text {
            Layout.fillWidth: true
            text:           root.player?.trackTitle || "Unknown title"
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 22
            font.weight:    600
            color:          Theme.fgMain
        }
        // Liked Songs only exist for Spotify
        MediaUi.LikeButton {
            visible: root.player === Svc.Media.spotify && Svc.SpotifyLike.configured && Svc.SpotifyLike.trackId !== ""
        }
    }
    Text {
        Layout.fillWidth: true
        text:           root.player?.trackArtist || "Unknown artist"
        elide:          Text.ElideRight
        font.family:    Theme.textFont
        font.pixelSize: 15
        color:          Theme.fgMuted
    }
    Text {
        Layout.fillWidth: true
        text:           root.player?.trackAlbum || "Unknown album"
        elide:          Text.ElideRight
        font.family:    Theme.textFont
        font.pixelSize: 15
        color:          Theme.accentBlue
    }

    // ── SEEK ──────────────────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 22
        spacing: 10

        Text {
            Layout.preferredWidth: 40
            horizontalAlignment: Text.AlignHCenter
            text:           root.timeStr(seek.isSeeking ? seek.seekPos : root.player?.position ?? -1)
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.features:  { "tnum": 1 }
            color:          Theme.fgMuted
        }
        MediaUi.SeekBar {
            id: seek
            Layout.fillWidth:       true
            Layout.preferredHeight: 20
            player:   root.player
            length:   root.unknownLength ? 0 : root.length
            position: root.player?.position ?? 0
            playing:  root.player?.isPlaying ?? false
            color:    Theme.accent
        }
        Text {
            Layout.preferredWidth: 40
            horizontalAlignment: Text.AlignHCenter
            text:           root.unknownLength ? "--:--" : root.timeStr(root.length)
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.features:  { "tnum": 1 }
            color:          Theme.fgMuted
        }
    }

    // ── CONTROLS ──────────────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 16
        spacing: 6

        MediaIconButton {
            icon:      "󰒝"
            iconSize:  18
            checked:   root.player?.shuffle ?? false
            disabled:  !(root.player?.shuffleSupported ?? false)
            onClicked: root.player.shuffle = !root.player.shuffle
        }
        MediaIconButton {
            icon:      "󰒮"
            disabled:  !(root.player?.canGoPrevious ?? false)
            onClicked: root.player.previous()
        }
        MediaIconButton {
            Layout.fillWidth: true
            icon:      root.player?.isPlaying ? "󰏤" : "󰐊"
            iconSize:  24
            checked:   root.player?.isPlaying ?? false
            disabled:  !(root.player?.canTogglePlaying ?? false)
            onClicked: root.player.togglePlaying()
        }
        MediaIconButton {
            icon:      "󰒭"
            disabled:  !(root.player?.canGoNext ?? false)
            onClicked: root.player.next()
        }
        MediaIconButton {
            icon:      root.player?.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"
            iconSize:  18
            checked:   (root.player?.loopState ?? MprisLoopState.None) !== MprisLoopState.None
            disabled:  !(root.player?.loopSupported ?? false)
            onClicked: {
                const s = root.player.loopState
                root.player.loopState = s === MprisLoopState.None  ? MprisLoopState.Track
                                      : s === MprisLoopState.Track ? MprisLoopState.Playlist
                                      : MprisLoopState.None
            }
        }
    }
}
