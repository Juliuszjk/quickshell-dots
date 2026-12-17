import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"
import "../media" as Media
import "../shared" as Shared

// MediaTab — the Dashboard's music page ("C · Search first"), Spotify only: a
// big search field over a content card on the left (the home: recently played,
// made for you, your playlists → an opened playlist, album or artist, with a
// breadcrumb back; typing shows search results), and the now-playing column for
// Svc.Media.spotify on the right ("Playing from" and Up next open the playing
// playlist on the left), over
// the old tab's slowly drifting shapes. The Lyrics toggle (or Ctrl+L) turns the
// left side into synced lyrics with a header in the search field's place; the
// toggle, Ctrl+L, the header's close button or Esc go back to the view it came
// from. A right click on a track opens its menu (Play, Add to queue). While
// Soloist is down the card shows that, with a button that restarts it. The
// library (Svc.SpotifyLibrary) is fetched only while this tab is shown.

Item {
    id: root

    property bool active:    true
    property real maxHeight: 500

    // Opened playlists, albums and artists, the shown one last (an album opened
    // from an artist sits on top of it); empty = the playlist grid. Search
    // results cover the left side while typing.
    property var    stack:      []
    property string returnTo:   ""      // query the first one was opened from (crumb back)
    property bool   lyricsMode: false

    readonly property var    shown: root.stack.length > 0 ? root.stack[root.stack.length - 1] : null
    readonly property string view:  !root.shown ? "grid" : root.shown.kind === "artist" ? "artist" : "playlist"
    readonly property string crumbFrom: root.stack.length > 1 ? root.stack[root.stack.length - 2].name
                                      : root.returnTo !== "" ? "Search “" + root.returnTo.trim() + "”" : "Your playlists"

    readonly property bool searching: search.text.trim() !== ""
    readonly property var  player:    Svc.Media.spotify
    readonly property bool soloistDown: Svc.SpotifyLibrary.soloistDown

    implicitHeight: root.maxHeight

    Binding {
        target:   Svc.SpotifyLibrary
        property: "running"
        value:    root.active
    }
    // A destroyed Binding doesn't restore the old value
    Component.onDestruction: {
        Svc.SpotifyLibrary.running = false
        if (root.ticking) Motion.release()
    }

    // Typing goes straight into the search field while the tab is shown
    Component.onCompleted: {
        if (root.active) search.focusInput()
        updateLyrics()
        if (root.ticking) Motion.acquire()
    }
    onActiveChanged: { if (root.active) search.focusInput(); else trackMenu.close(); updateLyrics() }
    // The track a menu was opened for may scroll or switch away
    onViewChanged:      trackMenu.close()
    onSearchingChanged: trackMenu.close()
    onShownChanged:     trackMenu.close()

    function showTrackMenu(track, scenePos) {
        const p = card.mapFromItem(null, scenePos.x, scenePos.y)
        trackMenu.popup(track, p.x, p.y)
    }

    // ── MOTION ────────────────────────────────────────────────────────────────
    // The background shapes step on the shared 60 fps clock, only while shown
    // and playing
    readonly property bool ticking: root.active && root.visible && (root.player?.isPlaying ?? false)
    onTickingChanged: ticking ? Motion.acquire() : Motion.release()

    Connections {
        target:  Motion
        enabled: root.ticking
        function onTick(dt) { shapes.step(dt) }
    }

    // ── NAVIGATION ────────────────────────────────────────────────────────────
    // Opening from search starts a new trail back to that query
    function open(item) {
        if (root.searching || root.stack.length === 0) {
            root.returnTo = root.searching ? search.text : ""
            root.stack = [item]
        } else {
            root.stack = root.stack.concat([item])
        }
        root.show(item)
        search.text = ""
        search.focusInput()
    }
    // From the player column: a fresh trail with just that list, out of lyrics
    // mode and search
    function openFresh(item) {
        if (root.lyricsMode) root.setLyrics(false)
        search.text = ""
        root.returnTo = ""
        if (!(root.stack.length === 1 && root.shown.uri === item.uri)) {
            root.stack = [item]
            root.show(item)
        }
        search.focusInput()
    }
    function show(item) {
        if (item.kind === "artist") Svc.SpotifyLibrary.openArtist(item)
        else Svc.SpotifyLibrary.openPlaylist(item)
    }
    function back() {
        root.stack = root.stack.slice(0, -1)
        if (root.shown) {
            root.show(root.shown)
        } else {
            Svc.SpotifyLibrary.closePlaylist()
            Svc.SpotifyLibrary.closeArtist()
            if (root.returnTo !== "") search.text = root.returnTo
            root.returnTo = ""
        }
        search.focusInput()
    }
    // A pasted playlist link: pin it (or open it when it's already there)
    function pinPasted() {
        const lib = Svc.SpotifyLibrary
        lib.pin(() => {
            const p = lib.playlists.find(x => x.id === lib.pinId)
            search.text = ""
            if (p) root.open(p)
        })
    }
    function setLyrics(on) {
        root.lyricsMode = on
        if (on) root.forceActiveFocus()
        else search.focusInput()
    }

    // Esc closes an open menu, leaves lyrics mode, then clears the search;
    // otherwise it goes on to the drawer, which closes
    Keys.onEscapePressed: (event) => {
        if (home.menuOpen) home.closeMenu()
        else if (trackMenu.shown) trackMenu.close()
        else if (nowPlaying.menuOpen) nowPlaying.closeMenu()
        else if (root.lyricsMode) root.setLyrics(false)
        else if (root.searching) search.text = ""
        else event.accepted = false
    }
    // Ctrl+L toggles lyrics mode; plain letters belong to the search field, which
    // passes unknown Ctrl combinations up to here
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_L && (event.modifiers & Qt.ControlModifier)) {
            root.setLyrics(!root.lyricsMode)
            event.accepted = true
        }
    }

    // ── LYRICS ────────────────────────────────────────────────────────────────
    readonly property string trackKey: root.player ? root.player.trackArtist + "\u0001" + root.player.trackTitle : ""
    function updateLyrics() {
        if (!root.active) return
        if (root.player) Svc.Lyrics.setTrack(root.player.trackArtist, root.player.trackTitle, root.player.trackAlbum,
                                             root.player.lengthSupported ? root.player.length : 0)
        else Svc.Lyrics.clearTrack()
    }
    onTrackKeyChanged: updateLyrics()

    // Behind the whole tab
    Media.BackgroundShapes {
        id: shapes
        anchors.fill: parent
    }

    RowLayout {
        anchors.fill: parent
        spacing: Theme.gapCard

        // ── LEFT ──────────────────────────────────────────────────────────────
        ColumnLayout {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            spacing: Theme.gapCard

            Item {
                Layout.fillWidth:       true
                Layout.preferredHeight: Theme.btnH

                Media.SearchField {
                    id: search
                    anchors.fill: parent
                    opacity: root.lyricsMode ? 0 : 1
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }

                    onTextChanged: Svc.SpotifyLibrary.setQuery(text)
                    onTabPressed:  if (root.searching) results.nextFilter()
                    // Enter plays the first track of the current results, or pins a pasted playlist
                    onAccepted: {
                        const lib = Svc.SpotifyLibrary
                        const first = (lib.results.tracks ?? [])[0]
                        if (lib.pinId !== "") root.pinPasted()
                        else if (root.searching && first && lib.resultsFor === text.trim()) lib.play(first.uri, false)
                    }
                }
                Media.LyricsHeader {
                    anchors.fill: parent
                    opacity: root.lyricsMode ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                    onCloseRequested: root.setLyrics(false)
                }
            }

            // One view at a time; switching cross-fades
            Shared.Tile {
                id: card
                Layout.fillWidth:  true
                Layout.fillHeight: true
                clip: true

                Item {
                    anchors.fill: parent
                    opacity: !root.soloistDown && !root.lyricsMode && !root.searching && root.view === "grid" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                    Media.HomeView {
                        id: home
                        anchors { fill: parent; margins: Theme.padCard }
                        onOpenRequested: p => root.open(p)
                    }
                }
                Item {
                    anchors.fill: parent
                    opacity: !root.soloistDown && !root.lyricsMode && !root.searching && root.view === "playlist" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                    Media.PlaylistView {
                        anchors { fill: parent; margins: Theme.padCard }
                        from: root.crumbFrom
                        onBackRequested: root.back()
                        onTrackMenuRequested: (t, p) => root.showTrackMenu(t, p)
                    }
                }
                Item {
                    anchors.fill: parent
                    opacity: !root.soloistDown && !root.lyricsMode && !root.searching && root.view === "artist" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                    Media.ArtistView {
                        anchors { fill: parent; margins: Theme.padCard }
                        from: root.crumbFrom
                        onBackRequested:  root.back()
                        onAlbumRequested: a => root.open(a)
                        onTrackMenuRequested: (t, p) => root.showTrackMenu(t, p)
                    }
                }
                Item {
                    anchors.fill: parent
                    opacity: !root.soloistDown && !root.lyricsMode && root.searching ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                    Media.SearchResults {
                        id: results
                        anchors { fill: parent; margins: Theme.padCard }
                        onOpenRequested: item => root.open(item)
                        onPinRequested:  root.pinPasted()
                        onTrackMenuRequested: (t, p) => root.showTrackMenu(t, p)
                    }
                }
                Item {
                    anchors.fill: parent
                    opacity: !root.soloistDown && root.lyricsMode ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                    Media.LyricList {
                        anchors { fill: parent; topMargin: 6; bottomMargin: 6 }
                    }
                }
                // Soloist is down: nothing can play, whatever the view
                Item {
                    anchors.fill: parent
                    opacity: root.soloistDown ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                    Media.StatusNote {
                        readonly property var lib: Svc.SpotifyLibrary
                        readonly property bool starting: lib.restartingSoloist || lib.soloistState === "activating"
                        anchors.centerIn: parent
                        glyph:  "󰓄"
                        title:  starting ? "Starting Soloist…"
                              : lib.soloistState === "active" ? "Soloist isn't answering" : "Soloist isn't running"
                        detail: starting ? "It waits for the network and signs in to Spotify first."
                              : "Music plays through the Soloist service, so nothing can play right now."
                        action: starting ? "" : "Try again"
                        onActionClicked: lib.restartSoloist()
                    }
                }

                // ── TRACK MENU ────────────────────────────────────────────────
                // Any click or scroll outside the open menu closes it
                MouseArea {
                    anchors.fill:    parent
                    visible:         trackMenu.shown
                    z:               9
                    acceptedButtons: Qt.AllButtons
                    onPressed: trackMenu.close()
                    onWheel:   trackMenu.close()
                }
                Media.TileMenu {
                    id: trackMenu
                    bounds:  card
                    actions: [{ a: "play",  i: "󰐊", l: "Play" },
                              { a: "queue", i: "󰐒", l: "Add to queue" }]
                    onPicked: (action, t) => {
                        const lib = Svc.SpotifyLibrary
                        if (action === "queue") lib.addToQueue(t.uri)
                        // Played from the list it was opened in, the list goes on after it
                        else if (t.index >= 0 && lib.playlist?.uri === t.context) lib.playAt(t.index)
                        else lib.play(t.uri, false)
                    }
                }
            }
        }

        // ── NOW PLAYING ───────────────────────────────────────────────────────
        Media.NowPlaying {
            id: nowPlaying
            Layout.preferredWidth: 262
            Layout.fillHeight:     true
            lyricsOn:        root.lyricsMode
            contextEntry:    Svc.SpotifyLibrary.playingFrom
            onLyricsToggled: root.setLyrics(!root.lyricsMode)
            onOpenRequested: e => root.openFresh(e)
        }
    }
}
