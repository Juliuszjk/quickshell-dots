pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Media — MPRIS players, through native Quickshell.Services.Mpris.
// `spotify` feeds the Dashboard's media tile (Spotify only on purpose: other players such
// as Vivaldi were detected badly); `playing` is whatever plays right now (bar title).
// Quickshell reports position/length in seconds, but position only updates when
// asked, so it's refreshed every `tickMs` while a player plays.

Singleton {
    id: root

    readonly property int tickMs: 500

    readonly property var players: Mpris.players.values

    readonly property var spotifyPlayers: players.filter(p =>
        (p.identity || "").toLowerCase().includes("spotify") || (p.busName || "").toLowerCase().includes("spotify"))

    // Playing → paused → any Spotify instance
    readonly property MprisPlayer spotify: spotifyPlayers.find(p => p.isPlaying)
        ?? spotifyPlayers.find(p => p.playbackState === MprisPlaybackState.Paused)
        ?? spotifyPlayers[0] ?? null

    readonly property MprisPlayer playing: players.find(p => p.isPlaying) ?? null

    Timer {
        interval: root.tickMs
        repeat:   true
        running:  root.players.some(p => p.isPlaying)
        onTriggered: {
            for (const p of root.players)
                if (p.isPlaying) p.positionChanged()
        }
    }
}
