import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"
import "../shared" as Shared

// NowPlaying — the Media tab's right column for Spotify (Svc.Media.spotify; the
// tab is Spotify-only on purpose, so there is no player picker). The cover
// fills the column's top edge to edge, with title, artist and the heart on a
// scrim at its bottom; below it the seek bar, shuffle / previous / play / next /
// repeat, "Playing from <playlist>" (click opens it on the left), Soloist's
// "Up next" queue (click a row to jump there and open the playlist), the
// Spotify Connect device menu (Soloist first; picking one moves playback
// there; the pill names the device playing when it isn't Soloist) and the
// Lyrics toggle (Ctrl+L). The whole
// column is tinted by the cover's dominant colour, sampled once per track from
// a 32×32 copy of the cover (a theme accent tint for grey covers).

Shared.Tile {
    id: root

    property bool lyricsOn: false
    // What Soloist plays from, as a playlist / album / artist entry the tab can
    // open (null when it can't be named)
    property var  contextEntry: null
    signal lyricsToggled()
    signal openRequested(var entry)

    readonly property bool menuOpen: deviceMenu.shown
    function closeMenu() { deviceMenu.close() }
    onVisibleChanged: if (!visible) deviceMenu.close()

    readonly property MprisPlayer player: Svc.Media.spotify
    readonly property real  length:    root.player?.lengthSupported ? root.player.length : 0
    readonly property bool  unknownLength: root.length <= 0 || root.length > 2147483647
    readonly property string artUrl:   root.player?.trackArtUrl || ""
    property string lastArtUrl: ""

    // Keep the last cover while the next one loads, so it doesn't blink
    onArtUrlChanged: if (root.artUrl.length > 0) root.lastArtUrl = root.artUrl

    function timeStr(secs) {
        if (!(secs >= 0)) return "--:--"
        const h = Math.floor(secs / 3600)
        const m = Math.floor(secs % 3600 / 60)
        const s = String(Math.floor(secs % 60)).padStart(2, "0")
        return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + s : m + ":" + s
    }

    // ── TINT ──────────────────────────────────────────────────────────────────
    // The tint's alpha is its strength: a colourful cover tints fully, a grey
    // one (or none) falls back to a faint accent, close to the plain theme look
    readonly property color fallbackTint: Qt.alpha(Theme.accent, 0.5)
    property color tint: root.fallbackTint
    Behavior on tint { ColorAnimation { duration: 300; easing.type: Easing.OutQuad } }

    // Surface tint right under the cover and at the bottom (× tint strength)
    readonly property real tintUnder:  0.42
    readonly property real tintBottom: 0.06
    // The opaque colour the surface shows under the cover, for the scrim to fade into
    readonly property color surfaceAtCover: Qt.tint(Qt.tint(Theme.bgCard, Theme.subtleFill),
                                                    Qt.alpha(root.tint, root.tintUnder * root.tint.a))

    // Hue histogram of the sample, weighted by chroma: the strongest hue wins,
    // its pixels' average colour is the tint. Too little colour → fallback.
    function pickTint(data) {
        const bins = []
        for (let i = 0; i < 12; i++) bins.push({ w: 0, r: 0, g: 0, b: 0 })
        let total = 0
        for (let i = 0; i < data.length; i += 4) {
            const r = data[i] / 255, g = data[i + 1] / 255, b = data[i + 2] / 255
            const max = Math.max(r, g, b), min = Math.min(r, g, b), c = max - min
            if (c < 0.08) continue
            let h = max === r ? ((g - b) / c) % 6 : max === g ? (b - r) / c + 2 : (r - g) / c + 4
            if (h < 0) h += 6
            const bin = bins[Math.floor(h * 2) % 12]
            bin.w += c; bin.r += r * c; bin.g += g * c; bin.b += b * c
            total += c
        }
        const n = data.length / 4
        let best = bins[0]
        for (const bin of bins) if (bin.w > best.w) best = bin
        if (n === 0 || total / n < 0.05 || best.w / n < 0.025) return root.fallbackTint
        const dom = Qt.rgba(best.r / best.w, best.g / best.w, best.b / best.w, 1)
        // Keep it a mid-dark, not garish colour so light text stays readable
        return Qt.hsla(dom.hslHue, Math.min(Math.max(dom.hslSaturation, 0.35), 0.7),
                       Math.min(Math.max(dom.hslLightness, 0.32), 0.48), 1)
    }

    // The canvas loads the cover itself (drawImage of an Image item would load
    // its URL again, asynchronously) and draws it at 32×32 for the histogram
    Canvas {
        id: sampler

        readonly property string url: root.lastArtUrl
        property string held: ""

        width:   32
        height:  32
        opacity: 0

        function sample() {
            if (sampler.held !== "") sampler.unloadImage(sampler.held)
            sampler.held = sampler.url
            if (sampler.url === "") root.tint = root.fallbackTint
            else if (sampler.isImageLoaded(sampler.url)) sampler.requestPaint()
            else sampler.loadImage(sampler.url)
        }
        onUrlChanged:         sample()
        Component.onCompleted: sample()
        onImageLoaded:        requestPaint()
        onPaint: {
            if (sampler.url === "" || !sampler.isImageLoaded(sampler.url)) return
            if (sampler.isImageError(sampler.url)) { root.tint = root.fallbackTint; return }
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.drawImage(sampler.url, 0, 0, width, height)
            root.tint = root.pickTint(ctx.getImageData(0, 0, width, height).data)
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusOuter
        gradient: Gradient {
            GradientStop { position: 0;               color: Qt.alpha(root.tint, root.tintUnder * root.tint.a) }
            GradientStop { position: cover.height / Math.max(1, root.height)
                           color: Qt.alpha(root.tint, root.tintUnder * root.tint.a) }
            GradientStop { position: 1;               color: Qt.alpha(root.tint, root.tintBottom * root.tint.a) }
        }
    }

    // ── COVER ─────────────────────────────────────────────────────────────────
    // Square unless the column is too short for the controls, "Playing from"
    // and two queue rows
    CoverArt {
        id: cover
        width:  root.width
        height: Math.max(0, Math.min(root.width, root.height - 266))
        radius:         0
        topLeftRadius:  Theme.radiusOuter
        topRightRadius: Theme.radiusOuter
        source: root.lastArtUrl
    }
    Rectangle {
        anchors { left: cover.left; right: cover.right; bottom: cover.bottom }
        height: cover.height * 0.58
        gradient: Gradient {
            GradientStop { position: 0;    color: Qt.alpha(root.surfaceAtCover, 0) }
            GradientStop { position: 0.45; color: Qt.alpha(root.surfaceAtCover, 0.55) }
            GradientStop { position: 1;    color: Qt.alpha(root.surfaceAtCover, 0.96) }
        }
    }

    // ── TITLE ─────────────────────────────────────────────────────────────────
    RowLayout {
        anchors { left: cover.left; right: cover.right; bottom: cover.bottom
                  leftMargin: 14; rightMargin: 8; bottomMargin: 8 }
        spacing: 6

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text:               root.player?.trackTitle || "Nothing playing"
                elide:              Text.ElideRight
                font.family:        Theme.textFont
                font.pixelSize:     18
                font.weight:        700
                font.letterSpacing: -0.2
                color:              Theme.fgMain
            }
            Text {
                Layout.fillWidth: true
                text:           root.player ? (root.player.trackArtist || "Unknown artist") : "Pick something on the left"
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
        }
        Shared.LikeButton {
            Layout.alignment: Qt.AlignBottom
            size:    36
            visible: Svc.SpotifyLike.configured && Svc.SpotifyLike.trackId !== ""
        }
    }

    ColumnLayout {
        anchors { top: cover.bottom; left: parent.left; right: parent.right; bottom: parent.bottom
                  topMargin: 6; leftMargin: Theme.padCard; rightMargin: Theme.padCard; bottomMargin: Theme.padCard }
        spacing: 8

        // ── SEEK ──────────────────────────────────────────────────────────────
        ColumnLayout {
            Layout.fillWidth:   true
            Layout.leftMargin:  2
            Layout.rightMargin: 2
            spacing: 2

            Shared.SeekBar {
                id: seek
                Layout.fillWidth:       true
                Layout.preferredHeight: 18
                wave:     false
                player:   root.player
                length:   root.unknownLength ? 0 : root.length
                position: root.player?.position ?? 0
                playing:  root.player?.isPlaying ?? false
                color:    Theme.accent
            }
            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text:           root.timeStr(seek.isSeeking ? seek.seekPos : root.player?.position ?? -1)
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                    font.features:  { "tnum": 1 }
                    color:          Theme.fgMuted
                }
                Text {
                    text:           root.unknownLength ? "--:--" : root.timeStr(root.length)
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                    font.features:  { "tnum": 1 }
                    color:          Theme.fgMuted
                }
            }
        }

        // ── CONTROLS ──────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 0
            opacity: root.player ? 1 : 0.4

            Lib.MediaButton {
                size: 31
                icon: "󰒟"
                tint: root.player?.shuffle ? Theme.accent : Theme.fgMuted
                opacity: root.player?.shuffleSupported ? 1 : 0.4
                onClicked: if (root.player?.shuffleSupported) root.player.shuffle = !root.player.shuffle
            }
            Item { Layout.fillWidth: true }
            Lib.MediaButton {
                size: 41
                icon: "󰒮"
                tint: Theme.fgMain
                onClicked: if (root.player?.canGoPrevious) root.player.previous()
            }
            Item { Layout.fillWidth: true }
            RoundButton {
                size:      Theme.btnH
                iconSize:  26
                filled:    true
                icon:      root.player?.isPlaying ? "󰏤" : "󰐊"
                onClicked: if (root.player?.canTogglePlaying) root.player.togglePlaying()
            }
            Item { Layout.fillWidth: true }
            Lib.MediaButton {
                size: 41
                icon: "󰒭"
                tint: Theme.fgMain
                onClicked: if (root.player?.canGoNext) root.player.next()
            }
            Item { Layout.fillWidth: true }
            Lib.MediaButton {
                readonly property var loop: root.player?.loopState ?? MprisLoopState.None
                size: 31
                icon: loop === MprisLoopState.Track ? "󰑘" : "󰑖"
                tint: loop !== MprisLoopState.None ? Theme.accent : Theme.fgMuted
                opacity: root.player?.loopSupported ? 1 : 0.4
                onClicked: {
                    if (!root.player?.loopSupported) return
                    root.player.loopState = loop === MprisLoopState.None  ? MprisLoopState.Playlist
                                          : loop === MprisLoopState.Playlist ? MprisLoopState.Track
                                          : MprisLoopState.None
                }
            }
        }

        // ── PLAYING FROM ──────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: 30
            Layout.topMargin:       4
            Layout.leftMargin:      -4
            Layout.rightMargin:     -4
            visible: root.contextEntry !== null
            radius:  Theme.radiusInner - 6
            color:   fromMouse.containsMouse ? Theme.subtleFillHover : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }

            RowLayout {
                anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
                spacing: 8

                Text {
                    text:           root.contextEntry?.kind === "artist" ? "󰀄"
                                  : root.contextEntry?.kind === "album" ? "󰀥" : "󰲸"
                    font.family:    Theme.iconFont
                    font.pixelSize: 15
                    color:          Theme.fgMuted
                }
                Text {
                    text:           "Playing from"
                    font.family:    Theme.textFont
                    font.pixelSize: 12
                    color:          Theme.fgMuted
                }
                Text {
                    Layout.fillWidth: true
                    text:           root.contextEntry?.name ?? ""
                    elide:          Text.ElideRight
                    font.family:    Theme.textFont
                    font.pixelSize: 12
                    font.weight:    600
                    color:          fromMouse.containsMouse ? Theme.accent : Theme.fgMain
                }
                Text {
                    text:           "󰅂"
                    font.family:    Theme.iconFont
                    font.pixelSize: 14
                    color:          Theme.fgMuted
                }
            }
            MouseArea {
                id: fromMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    root.openRequested(root.contextEntry)
            }
        }

        // ── UP NEXT ───────────────────────────────────────────────────────────
        RowLayout {
            id: upNextRow
            Layout.fillWidth:   true
            Layout.topMargin:   root.contextEntry !== null ? 0 : 4
            Layout.leftMargin:  2
            Layout.rightMargin: 2

            Text {
                id: upNextLabel
                Layout.fillWidth: true
                text:               "UP NEXT"
                font.family:        Theme.textFont
                font.pixelSize:     11
                font.weight:        600
                font.letterSpacing: 0.6
                color:              Theme.fgMuted
            }

            // Spotify Connect devices; widens to name the device playing when
            // it isn't Soloist
            Rectangle {
                id: devicePill
                readonly property var  remote:  Svc.SpotifyLibrary.remoteDevice
                // What the row leaves for the name next to "UP NEXT" and Lyrics
                readonly property real maxName: Math.max(0, upNextRow.width - upNextLabel.implicitWidth
                                                         - lyricsPill.width - upNextRow.spacing * 2 - 44)
                implicitWidth:  devicePill.remote ? deviceRow.implicitWidth + 24 : 28
                implicitHeight: 28
                radius:       height / 2
                clip:         true
                color:        deviceMouse.containsMouse || deviceMenu.shown ? Theme.subtleFillHover : Theme.subtleFill
                border.width: 1
                border.color: Theme.outline
                Behavior on color         { ColorAnimation { duration: 150 } }
                Behavior on implicitWidth { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                Row {
                    id: deviceRow
                    anchors.centerIn: parent
                    spacing: devicePill.remote ? 6 : 0

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text:           devicePill.remote ? root.deviceGlyph(devicePill.remote.type) : "󰓃"
                        font.family:    Theme.iconFont
                        font.pixelSize: 14
                        color:          devicePill.remote || deviceMenu.shown ? Theme.accent : Theme.fgMuted
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible:        !!devicePill.remote
                        width:          Math.min(implicitWidth, devicePill.maxName)
                        text:           devicePill.remote ? root.deviceName(devicePill.remote.name) : ""
                        elide:          Text.ElideRight
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.weight:    600
                        color:          Theme.accent
                    }
                }
                MouseArea {
                    id: deviceMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked: {
                        Svc.SpotifyLibrary.loadDevices()
                        const p = devicePill.mapToItem(root, devicePill.width, devicePill.height + 4)
                        deviceMenu.popup(null, p.x - deviceMenu.width, p.y)
                    }
                }
            }

            // Lyrics mode toggle; hovering shows its shortcut above it
            Rectangle {
                id: lyricsPill
                implicitWidth:  lyricsRow.implicitWidth + 24
                implicitHeight: 28
                radius:       height / 2
                color:        root.lyricsOn ? Theme.accent : lyricsMouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill
                border.width: 1
                border.color: root.lyricsOn ? Theme.accent : Theme.outline
                Behavior on color { ColorAnimation { duration: 150 } }

                Row {
                    id: lyricsRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text:           "󰉾"
                        font.family:    Theme.iconFont
                        font.pixelSize: 14
                        color:          root.lyricsOn ? Theme.fgOnAccent : Theme.fgMuted
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text:           "Lyrics"
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.weight:    600
                        color:          root.lyricsOn ? Theme.fgOnAccent : Theme.fgMuted
                    }
                }
                MouseArea {
                    id: lyricsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked:    root.lyricsToggled()
                }

                KeyHint {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: 6 }
                    text:   "Ctrl+L"
                    color:  Colors.bg
                    border.color: Theme.border
                    opacity: lyricsMouse.containsMouse ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                }
            }
        }

        ListView {
            id: upNext
            Layout.fillWidth:   true
            Layout.fillHeight:  true
            Layout.leftMargin:  -6   // hover pills reach past the column's text edge
            Layout.rightMargin: -6
            visible: count > 0
            clip:    true
            spacing: 4
            model:   Svc.SpotifyLibrary.upNext
            boundsBehavior: Flickable.StopAtBounds

            // Clicking jumps there and opens the playing playlist on the left
            delegate: Rectangle {
                id: upRow
                required property var modelData
                required property int index
                width:  ListView.view.width
                height: 36
                radius: Theme.radiusInner - 6
                color:  upMouse.containsMouse ? Theme.subtleFillHover : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }

                MouseArea {
                    id: upMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked: {
                        Svc.SpotifyLibrary.playFromQueue(upRow.index)
                        if (root.contextEntry) root.openRequested(root.contextEntry)
                    }
                }

                RowLayout {
                    anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
                    spacing: 8

                    CoverArt {
                        Layout.preferredWidth:  28
                        Layout.preferredHeight: 28
                        source: upRow.modelData.image
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text:           upRow.modelData.name
                            elide:          Text.ElideRight
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            font.weight:    500
                            color:          Theme.fgMain
                        }
                        Text {
                            Layout.fillWidth: true
                            text:           upRow.modelData.artists
                            elide:          Text.ElideRight
                            font.family:    Theme.textFont
                            font.pixelSize: 11
                            color:          Theme.fgMuted
                        }
                    }
                    Text {
                        text:           "󰐊"
                        font.family:    Theme.iconFont
                        font.pixelSize: 16
                        color:          Theme.accent
                        opacity:        upMouse.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                    }
                }
            }
        }
        Text {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            Layout.leftMargin: 2
            visible:           upNext.count === 0
            verticalAlignment: Text.AlignTop
            text:              "Nothing queued"
            font.family:       Theme.textFont
            font.pixelSize:    12
            color:             Theme.fgMuted
        }
    }
    // ── DEVICE MENU ───────────────────────────────────────────────────────────
    function deviceGlyph(type) {
        return { Computer: "󰌢", Smartphone: "󰄜", Tablet: "󰓶", TV: "󰔂", CastVideo: "󰄘", CastAudio: "󰄘",
                 Automobile: "󰄋", GameConsole: "󰊗" }[type] ?? "󰓃"
    }
    // A device's own name, or the alias private.json gives it
    function deviceName(name) { return Svc.Private.spotifyDeviceNames[name] ?? name }
    // The last list shows at once and updates when the fresh one comes in
    readonly property var deviceRows: {
        const lib = Svc.SpotifyLibrary
        if (lib.devicesError === "noauth") return [{ a: "login", i: "󰓇", l: "Sign in to Spotify" }]
        if (lib.devices.length === 0)
            return [{ a: "", i: "󰓃", l: lib.devicesLoading ? "Looking for devices…"
                                     : lib.devicesError !== "" ? "Couldn't list devices" : "No devices found" }]
        return lib.devices.map((d, n) => ({ a: "device", n: n, i: root.deviceGlyph(d.type), l: root.deviceName(d.name), on: d.active }))
    }

    // Any click or scroll outside the open menu closes it
    MouseArea {
        anchors.fill:    parent
        visible:         deviceMenu.shown
        z:               9
        acceptedButtons: Qt.AllButtons
        onPressed: deviceMenu.close()
        onWheel:   deviceMenu.close()
    }
    TileMenu {
        id: deviceMenu
        bounds:  root
        actions: root.deviceRows
        onPicked: (action, e, row) => {
            if (action === "login") Svc.SpotifyLike.login()
            else Svc.SpotifyLibrary.transfer(Svc.SpotifyLibrary.devices[row.n])
        }
    }
}
