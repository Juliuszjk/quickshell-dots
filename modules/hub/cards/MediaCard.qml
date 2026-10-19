import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Quickshell.Io
import Quickshell
import Quickshell.Services.Mpris

import "../../../components" as Lib
import "../../../theme.js" as Theme

// MediaCard — MPRIS now-playing card for the Hub panel.
//
// Shows album art, title, artist, progress and playback controls.
// Clicking the card opens the standalone now_playing overlay.
// Auto-hides when nothing has been playing for > 60 seconds.

Rectangle {
    id: root

    signal closeRequested()

    // ── TUNABLES ──────────────────────────────────────────────────────────────


    readonly property var wavyParams: ({
        fps:       24,
        speed:     1.0,
        amplitude: 2.5,
        frequency: 0.15,
        lineWidth:  2.5,
        gap:        6
    })

    readonly property string _qsRoot: Qt.resolvedUrl("../../").toString().replace("file://", "")

    // ── DEFAULT PALETTE (overridden by colour extraction from album art) ───────
    property color accentColor: Qt.rgba(0.85, 0.85, 0.85, 1)
    property color titleColor:  Qt.rgba(1, 1, 1, 0.95)
    property color artistColor: Qt.rgba(1, 1, 1, 0.65)
    property color timeColor:   Qt.rgba(1, 1, 1, 0.45)
    property color bgTint:      Qt.rgba(1, 1, 1, 0.06)

    // ── VISIBILITY / ANIMATION ────────────────────────────────────────────────
    // Card is always visible — collapses only if there is truly no player at all.
    property real animH: root.hasPlayer ? 120 : 0
    implicitHeight: animH
    Behavior on animH   { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    visible: animH > 1
    opacity: root.hasPlayer ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 170 } }

    radius: 24
    color:  Theme.bgCard
    clip:   true

    // Rounded clip mask — required because clip: true alone doesn't clip child images
    layer.enabled: root.visible
    layer.smooth:  true
    layer.effect: OpacityMask {
        maskSource: Rectangle { width: root.width; height: root.height; radius: root.radius }
    }

    // ── PLAYER SELECTION ──────────────────────────────────────────────────────
    // Prefer currently playing → paused → first available
    property var players:        Mpris.players.values
    property MprisPlayer player: null

    function pickPlayer() {
        const ps = (root.players || []).filter(p => {
            const identity = (p.identity || "").toLowerCase()
            const bus = (p.busName || "").toLowerCase()
            return identity.includes("spotify") || bus.includes("spotify")
        })

        if (!ps.length) { 
            root.player = null
            return 
        }

        root.player = ps.find(p => p?.isPlaying)
            ?? ps.find(p => p?.playbackState === MprisPlaybackState.Paused)
            ?? ps[0]
    }

    Timer {
        interval:         1500
        repeat:           true
        running:          true
        triggeredOnStart: true
        onTriggered:      root.pickPlayer()
    }

    property bool hasPlayer: root.player !== null
    property bool isPlaying: root.player ? root.player.isPlaying : false

    // ── PAUSE GRACE PERIOD ────────────────────────────────────────────────────
    onPlayerChanged: {
        root.prevRawPos = -1
        root.resetTimeFromPlayer(true)
        root.syncMetadata(true)
    }

    onIsPlayingChanged: {
        if (!root.pendingToggle) root.uiPlaying = root.isPlaying
    }

    property bool active: root.hasPlayer

    // ── METADATA ──────────────────────────────────────────────────────────────
    property string title:           "Not Playing"
    property string artist:          "System Audio"
    property string artUrl:          ""
    property string lastGoodArtUrl:  ""

    // Use the last known art URL while a new one loads to avoid blank flicker
    property string effectiveArtUrl: (root.artUrl && root.artUrl.length > 0)
                                     ? root.artUrl
                                     : root.lastGoodArtUrl

    function syncMetadata(force) {
        if (!root.player) {
            root.title  = "Not Playing"
            root.artist = "System Audio"
            root.artUrl = ""
            return
        }
        const nt = root.player.trackTitle  || "Not Playing"
        const na = root.player.trackArtist || "System Audio"
        const nu = root.player.trackArtUrl || ""
        if (force || nt !== root.title)  root.title  = nt
        if (force || na !== root.artist) root.artist = na
        if (force || nu !== root.artUrl) root.artUrl = nu
    }

    onArtUrlChanged: {
        if (root.artUrl?.length > 0) root.lastGoodArtUrl = root.artUrl
    }

    // ── PLAY/PAUSE OPTIMISTIC STATE ───────────────────────────────────────────
    // uiPlaying leads the real state by pendingToggle ms to avoid icon flicker
    // when the MPRIS signal lags behind the button press.
    property bool uiPlaying:     root.isPlaying
    property bool pendingToggle: false

    Timer {
        id:       pendingTimer
        interval: 1400
        repeat:   false
        onTriggered: root.pendingToggle = false
    }

    Connections {
        target: root.player

        function onPlaybackStateChanged() {
            if (!root.pendingToggle && root.player) {
                root.uiPlaying = root.player.isPlaying
            }
        }
        function onTrackTitleChanged()  { root.syncMetadata(true); root.resetTimeFromPlayer(true) }
        function onTrackArtistChanged() { root.syncMetadata(true); root.resetTimeFromPlayer(true) }
        function onTrackArtUrlChanged() { root.syncMetadata(true) }
        function onLengthChanged()      { root.resetTimeFromPlayer(true) }
        function onPositionChanged()    { /* handled by poll timer */ }
    }

    // ── TIME TRACKING ─────────────────────────────────────────────────────────
    // MPRIS exposes length/position in varying units (µs, ms, s, ns depending
    // on the player). pickTimeDiv / pickPosDiv auto-detect the right divisor.
    property real   lenSec:     0
    property real   displayPos: 0
    property bool   isSeeking:  false   // true while user drags the progress bar
    property real   seekPos:    0        // candidate position during drag (seconds)
    property real   lenDiv:     1000000   // divisor for length (default: µs → s)
    property real   posDiv:     1000000   // divisor for position (default: µs → s)
    property string trackKey:   ""        // title|artist|art fingerprint for change detection
    property real   prevRawPos: -1        // last raw position sample (rewind detection)

    function makeTrackKey() {
        if (!root.player) return ""
        return (root.player.trackTitle  || "") + "|" +
               (root.player.trackArtist || "") + "|" +
               (root.player.trackArtUrl || "")
    }

    // Returns the best divisor to convert a raw length value to seconds.
    // Scores each candidate by how "sane" the resulting value looks (0.2s–48h).
    function pickTimeDiv(raw) {
        const n = Number(raw) || 0
        if (!isFinite(n) || n <= 0) return 1000000
        const divs = [1, 1000, 1000000, 1000000000]
        let best = 1000000, bestScore = -1e9
        for (const d of divs) {
            const s = n / d
            if (!isFinite(s) || s <= 0) continue
            let score = (s >= 0.2 && s <= 172800) ? 80 : -100
            if (s >= 30 && s <= 21600) score += 60
            if (d === 1000000) score += 10   // prefer µs (most common)
            if (score > bestScore) { bestScore = score; best = d }
        }
        return best
    }

    // Returns the best divisor for a raw position value,
    // cross-checking against the already-known track length in seconds.
    function pickPosDiv(rawPos, lenSeconds, preferredDiv) {
        const p = Number(rawPos) || 0
        if (!isFinite(p) || p <= 0) return preferredDiv || 1000000
        if (!(lenSeconds > 0)) return pickTimeDiv(p)
        const divs = [1, 1000, 1000000, 1000000000]
        let best = preferredDiv || 1000000, bestScore = -1e9
        for (const d of divs) {
            const ps = p / d
            if (!isFinite(ps) || ps < 0) continue
            let score = ps <= lenSeconds * 1.2 ? 120 : -150
            const ratio = ps / Math.max(1, lenSeconds)
            if (ratio >= 0 && ratio <= 1.2) score += 20
            if (ratio >= 0.001) score += 10
            if (d === 1000000) score += 8
            if (score > bestScore) { bestScore = score; best = d }
        }
        return best
    }

    // Full reset — called on track change or player change.
    function resetTimeFromPlayer(forceKeyReset) {
        if (!root.player) {
            root.lenSec = 0; root.displayPos = 0; root.trackKey = ""
            root.lenDiv = 1000000; root.posDiv = 1000000; root.prevRawPos = -1
            return
        }
        const rawLen = Number(root.player.length)   || 0
        const rawPos = Number(root.player.position) || 0
        root.lenDiv     = pickTimeDiv((rawLen > 0) ? rawLen : rawPos)
        root.lenSec     = rawLen > 0 ? rawLen / root.lenDiv : 0
        root.posDiv     = pickPosDiv(rawPos, root.lenSec, root.lenDiv)
        const ps        = rawPos > 0 ? rawPos / root.posDiv : 0
        root.displayPos = root.lenSec > 0 ? Math.max(0, Math.min(root.lenSec, ps)) : Math.max(0, ps)
        if (forceKeyReset) root.trackKey = makeTrackKey()
    }

    function readLenSec() {
        if (!root.player) return 0
        const raw = Number(root.player.length) || 0
        return (isFinite(raw) && raw > 0) ? raw / root.lenDiv : 0
    }

    function readPosSec() {
        if (!root.player) return 0
        const raw = Number(root.player.position) || 0
        return (isFinite(raw) && raw >= 0) ? raw / root.posDiv : 0
    }

    // Position / metadata poll — runs only while card is visible
    Timer {
        interval:         300
        repeat:           true
        running:          root.visible && root.hasPlayer && !root.isSeeking
        triggeredOnStart: true
        onTriggered: {
            if (!root.player) {
                root.displayPos = 0; root.lenSec = 0
                root.trackKey = ""; root.prevRawPos = -1
                return
            }

            root.syncMetadata(false)

            const rawLen = Number(root.player.length)   || 0
            const rawPos = Number(root.player.position) || 0

            // Track fingerprint changed → full reset
            const k = root.makeTrackKey()
            if (k !== root.trackKey) {
                root.resetTimeFromPlayer(true)
                root.trackKey = k
                root.prevRawPos = rawPos
                return
            }

            // Position jumped backward > 30s → treat as seek/restart
            if (root.prevRawPos >= 0 && rawPos >= 0 && (root.prevRawPos - rawPos) > 30000) {
                root.resetTimeFromPlayer(true)
                root.trackKey = root.makeTrackKey()
                root.prevRawPos = rawPos
                return
            }

            root.prevRawPos = rawPos

            // Incremental length update
            if (rawLen > 0) {
                const newDiv = root.pickTimeDiv(rawLen)
                const newLen = rawLen / newDiv
                if (Math.abs(newLen - root.lenSec) > 2) {
                    root.lenDiv = newDiv
                    root.lenSec = newLen
                } else {
                    root.lenSec = root.readLenSec()
                }
            } else if (!(root.lenSec > 0)) {
                root.lenSec = 0
            }

            root.posDiv     = root.pickPosDiv(rawPos, root.lenSec, root.lenDiv)
            const p         = root.readPosSec()
            root.displayPos = root.lenSec > 0
                              ? Math.max(0, Math.min(root.lenSec, p))
                              : Math.max(0, p)
        }
    }

    // ── TIME FORMATTING ───────────────────────────────────────────────────────
    function fmt(s) {
        if (isNaN(s) || s < 0) return "0:00"
        const h  = Math.floor(s / 3600)
        const m  = Math.floor((s % 3600) / 60)
        const ss = Math.floor(s % 60)
        const secStr = (ss < 10 ? "0" : "") + ss
        return h > 0
               ? h + ":" + (m < 10 ? "0" : "") + m + ":" + secStr
               : m + ":" + secStr
    }

    function fmtLen() { return root.lenSec > 0.5 ? root.fmt(root.lenSec) : "--:--" }

    // ── PALETTE EXTRACTION ────────────────────────────────────────────────────
    // Samples a 6×6 grid of the album art thumbnail to compute an average colour,
    // then lifts it toward white for legibility against the dark blurred background.
    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r-a.r)*t, a.g + (b.g-a.g)*t, a.b + (b.b-a.b)*t, 1)
    }

    // Tiny off-screen image used only for grabToImage() colour sampling
    Image {
        id: artSample
        x: -1000; y: -1000
        width:  32
        height: 32
        source:     root.effectiveArtUrl
        sourceSize: Qt.size(32, 32)
        fillMode:    Image.PreserveAspectCrop
        visible:     false
        opacity:     0.0
        cache:       true
        asynchronous: true

        onStatusChanged: {
            if (!root.visible || !root.effectiveArtUrl) return
            if (status !== Image.Ready || !root.Window.window) return

            artSample.grabToImage(function(res) {
                if (!res?.image?.pixelColor) return
                const img = res.image
                const w = img.width, h = img.height
                if (w <= 0 || h <= 0) return

                let r = 0, g = 0, b = 0, n = 0
                for (let yy = 0; yy < 6; yy++) {
                    for (let xx = 0; xx < 6; xx++) {
                        const c = img.pixelColor(
                            Math.floor((xx + 0.5) * w / 6),
                            Math.floor((yy + 0.5) * h / 6)
                        )
                        r += c.r; g += c.g; b += c.b; n++
                    }
                }
                if (n <= 0) return

                const avg    = Qt.rgba(r/n, g/n, b/n, 1)
                const lifted = mix(avg, Qt.rgba(1, 1, 1, 1), 0.55)

                root.accentColor = lifted
                root.titleColor  = mix(lifted, Qt.rgba(1, 1, 1, 1), 0.4)
                root.artistColor = Qt.rgba(lifted.r, lifted.g, lifted.b, 0.75)
                root.timeColor   = Qt.rgba(lifted.r, lifted.g, lifted.b, 0.55)
                root.bgTint      = Qt.rgba(avg.r, avg.g, avg.b, 0.08)
            })
        }
    }

    // ── BACKGROUND ────────────────────────────────────────────────────────────
    Item {
        anchors.fill: parent

        // Source image (hidden — fed into FastBlur)
        Image {
            id: bgArt
            anchors.fill: parent
            source:      root.effectiveArtUrl
            fillMode:    Image.PreserveAspectCrop
            visible:     false
            cache:       true
            asynchronous: true
            sourceSize:  Qt.size(256, 256)
        }

        // Blurred art background
        FastBlur {
            anchors.fill: bgArt
            source:  bgArt
            radius:  80
            cached:  true
            visible: root.visible && root.effectiveArtUrl !== ""
        }

        // Dark scrim over art, or solid card colour when no art
        Rectangle {
            anchors.fill: parent
            color: root.effectiveArtUrl !== "" ? Qt.rgba(0, 0, 0, 0.65) : Theme.bgCard
        }

        // Subtle tint derived from album palette
        Rectangle { anchors.fill: parent; color: root.bgTint }
    }

    // Clicking the card focuses or launches Spotify
    MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        onClicked: {
            Quickshell.execDetached(["bash", "-lc", "pgrep -x spotify >/dev/null && hyprctl dispatch \"hl.dsp.focus({ window = 'class:Spotify' })\""])
            root.closeRequested()
        }
    }

    // ── CONTENT ───────────────────────────────────────────────────────────────
    RowLayout {
        anchors { fill: parent; margins: 10 }
        spacing: 8

        // Album art thumbnail
        Item {
            Layout.preferredWidth:  92
            Layout.preferredHeight: 92
            Layout.alignment: Qt.AlignVCenter

            Image {
                anchors.centerIn: parent
                width:  92
                height: 92
                source:      root.effectiveArtUrl
                fillMode:    Image.PreserveAspectCrop
                cache:       true
                asynchronous: true
                sourceSize:  Qt.size(128, 128)

                // Rounded clip
                layer.enabled: root.visible && root.effectiveArtUrl !== ""
                layer.smooth:  true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width:  92
                        height: 92
                        radius: 12
                    }
                }
            }
        }

        // Track info + progress + controls
        ColumnLayout {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            spacing: 0

            Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }

            // Title / artist / time
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text:           root.title
                    font.family:    Theme.textFont
                    font.pixelSize: 17
                    font.weight:    600
                    color:          root.titleColor
                    elide:          Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text:           root.artist
                    font.family:    Theme.textFont
                    font.pixelSize: 15
                    font.weight:    500
                    color:          root.artistColor
                    elide:          Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text:           root.fmt(root.displayPos) + " / " + root.fmtLen()
                    font.family:    Theme.textFont
                    font.pixelSize: 14
                    font.weight:    600
                    color:          root.timeColor
                    Layout.topMargin: 2
                }
            }

            Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }

            // Previous / wavy progress / next
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Lib.MediaButton {
                    icon: "󰒮"; size: 26; tint: root.accentColor
                    onClicked: if (root.player?.canGoPrevious) root.player.previous()
                }
                Item {
                    Layout.fillWidth:     true
                    Layout.leftMargin:    -10
                    Layout.rightMargin:   -10
                    Layout.preferredHeight: 20   // taller hit area for easier grab

                    // Seek handle — vertical bar at the current position
                    Rectangle {
                        id: seekHandle
                        property real frac: root.lenSec > 0.5
                                            ? (root.isSeeking ? root.seekPos : root.displayPos) / root.lenSec
                                            : 0
                        width:  2
                        height: root.isSeeking ? 14 : 10
                        radius: 1
                        color:  root.accentColor
                        opacity: root.lenSec > 0.5 ? 1.0 : 0.0
                        Behavior on height  { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                        Behavior on opacity { NumberAnimation { duration: 150 } }

                        x: Math.max(0, Math.min(parent.width - width, frac * parent.width - width / 2))
                        anchors.verticalCenter: parent.verticalCenter
                        z: 2
                    }

                    Lib.WavyProgress {
                        anchors.centerIn: parent
                        width:  parent.width
                        height: 10
                        value:      root.lenSec > 0.5
                                    ? (root.isSeeking ? root.seekPos : root.displayPos) / root.lenSec
                                    : 0
                        active:     root.uiPlaying && root.visible && !root.isSeeking
                        color:      root.isSeeking ? Qt.rgba(root.accentColor.r, root.accentColor.g,
                                                             root.accentColor.b, 0.7)
                                                   : root.accentColor
                        trackColor: Qt.rgba(1, 1, 1, 0.15)
                        fps:        root.wavyParams.fps
                        speed:      root.wavyParams.speed
                        amplitude:  root.wavyParams.amplitude
                        frequency:  root.wavyParams.frequency
                        lineWidth:  root.wavyParams.lineWidth
                        gap:        root.wavyParams.gap
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled:      root.lenSec > 0.5 && (root.player?.canSeek ?? false)
                        cursorShape:  Qt.PointingHandCursor
                        hoverEnabled: true

                        // Clamp drag position to [0, lenSec]
                        function posFromMouse(mx) {
                            return Math.max(0, Math.min(root.lenSec, (mx / width) * root.lenSec))
                        }

                        onPressed:  (e) => {
                            root.isSeeking = true
                            root.seekPos   = posFromMouse(e.x)
                        }
                        onPositionChanged: (e) => {
                            if (root.isSeeking)
                                root.seekPos = posFromMouse(e.x)
                        }
                        onReleased: (e) => {
                            if (root.lenSec > 0.5 && root.player?.canSeek) {
                                root.player.position = root.seekPos
                                root.displayPos      = root.seekPos
                            }
                            root.isSeeking = false
                        }
                        onCanceled: { root.isSeeking = false }
                    }
                }
                Lib.MediaButton {
                    icon: "󰒭"; size: 26; tint: root.accentColor
                    onClicked: if (root.player?.canGoNext) root.player.next()
                }
            }

            Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }
        }

        // Play / pause button
        Rectangle {
            id: playBtn
            Layout.preferredWidth:  42
            Layout.preferredHeight: 42
            Layout.alignment: Qt.AlignVCenter
            radius: 21
            color:  Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b,
                            playArea.containsMouse ? 0.20 : 0.12)
            Behavior on color { ColorAnimation { duration: 140 } }

            scale: playArea.pressed ? 0.90 : 1.0
            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

            // Play icon (visible when paused)
            Text {
                anchors.centerIn: parent
                text:           "󰐊"
                font.family:    Theme.iconFont
                font.pixelSize: 22
                color:          root.titleColor
                opacity:        root.uiPlaying ? 0.0 : 1.0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            // Pause icon (visible when playing)
            Text {
                anchors.centerIn: parent
                text:           "󰏤"
                font.family:    Theme.iconFont
                font.pixelSize: 22
                color:          root.titleColor
                opacity:        root.uiPlaying ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            MouseArea {
                id:           playArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked: {
                    if (!root.player?.canTogglePlaying) return
                    root.pendingToggle = true
                    pendingTimer.restart()
                    root.uiPlaying = !root.uiPlaying
                    root.player.togglePlaying()
                }
            }
        }
    }
}
