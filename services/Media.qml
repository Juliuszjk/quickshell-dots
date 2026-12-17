pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Media — MPRIS players, through native Quickshell.Services.Mpris.
// `spotify` feeds the Dashboard's media tile (Spotify only on purpose: other players such
// as Vivaldi were detected badly); `playing` is whatever plays right now (bar title);
// `active` is the Media tab's player: the one picked in its selector while it exists,
// else the one playing, else Spotify, else the first.
// Quickshell reports position/length in seconds, but position only updates when
// asked, so it's refreshed every `tickMs` while a player plays and something shows
// it: views call acquirePosition() while they show it and releasePosition() after.

Singleton {
    id: root

    readonly property int tickMs: 500

    property int positionUsers: 0

    function acquirePosition() { root.positionUsers++ }
    function releasePosition() { root.positionUsers = Math.max(0, root.positionUsers - 1) }

    // playerctld is a proxy that mirrors the last active player (the phone's
    // Spotify too), so it's left out as a duplicate
    readonly property var players: Mpris.players.values.filter(p => !(p.dbusName || "").includes("playerctld"))

    readonly property var spotifyPlayers: players.filter(p =>
        (p.identity || "").toLowerCase().includes("spotify") || (p.busName || "").toLowerCase().includes("spotify"))

    // KDE Connect mirrors the phone's Spotify ("Spotify - <phone>") with no track id,
    // and it also plays while the phone only remote-controls this computer
    function isRemote(p) { return (p.dbusName || "").includes("kdeconnect") }

    // Playing (local before the phone) → paused (likewise) → any Spotify instance
    readonly property MprisPlayer spotify: spotifyPlayers.find(p => p.isPlaying && !isRemote(p))
        ?? spotifyPlayers.find(p => p.isPlaying)
        ?? spotifyPlayers.find(p => p.playbackState === MprisPlaybackState.Paused && !isRemote(p))
        ?? spotifyPlayers.find(p => p.playbackState === MprisPlaybackState.Paused)
        ?? spotifyPlayers[0] ?? null

    readonly property MprisPlayer playing: players.find(p => p.isPlaying) ?? null

    property MprisPlayer manualActive: null
    readonly property MprisPlayer active: (root.manualActive && root.players.includes(root.manualActive) ? root.manualActive : null)
        ?? root.playing ?? root.spotify ?? root.players[0] ?? null

    // "Spotify", "Vivaldi"… for the selector
    function identity(p) {
        if (!p) return ""
        const id = p.identity || p.desktopEntry || p.busName || "Player"
        return id.charAt(0).toUpperCase() + id.slice(1)
    }

    Timer {
        interval: root.tickMs
        repeat:   true
        running:  root.positionUsers > 0 && root.players.some(p => p.isPlaying)
        onTriggered: {
            for (const p of root.players)
                if (p.isPlaying) p.positionChanged()
        }
    }
}
