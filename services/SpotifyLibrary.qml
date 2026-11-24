pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// SpotifyLibrary — the Media tab's Spotify side: your playlists (with the
// Spotify-made ones you played or pinned, e.g. Discover Weekly; any of them can
// be hidden), the recently played ones and the one playing, an opened
// playlist's or album's tracks (100 per page, more on demand, all of them while
// a filter is typed), an artist's popular tracks and albums, search, Soloist's
// "up next" queue (a track in it can be jumped to) and playing a URI. Runs
// scripts/spotify-like (Web API) and scripts/soloist-api (Soloist's local
// WebSocket) on demand only while `running` (the Media tab binds it to being
// shown), with one exception: on every Spotify track change `capture` stores
// the playing playlist's tracks from Soloist's queue, since the Web API hides
// Spotify-made playlists and that is the only source (one short process per
// track, no polling). Playlists and loaded tracks are kept for the session.
// Each view has its own error; a "noauth" answer flips Svc.SpotifyLike to
// signed out, so its browser login is the one way back in.

Singleton {
    id: root

    readonly property string likeScript: Quickshell.shellDir + "/scripts/spotify-like"
    readonly property string apiScript:  Quickshell.shellDir + "/scripts/soloist-api"
    readonly property int    debounceMs: 300
    readonly property int    queueSize:  10
    readonly property int    pageSize:   100
    readonly property int    filterPage: 500   // pages while a filter needs every track

    property bool running: false

    // ── STATE ─────────────────────────────────────────────────────────────────
    readonly property bool configured: SpotifyLike.configured
    // Per view: "noauth" or the last failed call's message
    property string playlistsError: ""
    property string tracksError:    ""
    property string artistError:    ""
    property string searchError:    ""

    // [{ id, uri, name, sub, count, image, played, playedAt, spotify, hidden? }]:
    // Liked Songs first, then by `played` (last played or pinned, epoch s);
    // `playedAt` is the last play alone (0 = never), `spotify` marks the
    // Spotify-made ones, hidden ones stay in the list
    property var  playlists:        []
    property bool playlistsLoading: false
    readonly property int recentSize: 6

    // Up to recentSize played, not hidden playlists (Liked Songs too), last played first
    readonly property var recent: root.playlists
        .filter(p => !p.hidden && (p.playedAt ?? 0) > 0)
        .sort((a, b) => b.playedAt - a.playedAt)
        .slice(0, root.recentSize)
    // The playlists entry Soloist plays from, or null
    readonly property var playingFrom: root.contextUri === "" ? null
        : (root.playlists.find(p => p.uri === root.contextUri) ?? null)

    // The opened playlist or album ({ kind: "album" } for albums); its tracks live
    // in `tracks` (a ListModel, so the next page appends without resetting the
    // list's scroll)
    property var  playlist:      null
    property int  total:         0
    property bool tracksLoading: false
    property bool unavailable:   false   // closed to the Web API: tracks come from `capture`
    property real cachedAt:      0       // when those were captured (epoch s), 0 = never
    property int  _nextOffset:   0
    property int  _tracksGen:    0       // bumped per opened list, so a stale answer is dropped
    property var  _cache:        ({})    // kind:id → { items, total, next, unavailable, at }
    readonly property ListModel tracks: ListModel {}

    // Filter inside the opened list; matches go to `filtered` (with their number `n`)
    property string filter: ""
    readonly property ListModel filtered: ListModel {}
    readonly property bool allLoaded: root.unavailable || root._nextOffset >= root.total

    // The opened artist ({ id, uri, name, image }) and what was found for it
    property var  artist:        null
    property var  artistData:    null    // { name, sub, image, tracks, albums } or { error }
    property bool artistLoading: false
    property var  _artistCache:  ({})

    property string query:      ""
    property string resultsFor: ""
    property bool   searching:  false
    property var    results:    ({ tracks: [], playlists: [], albums: [], artists: [] })

    // A pasted playlist link: its preview instead of search results
    readonly property string pinId: {
        const m = root.query.trim().match(/^(?:(?:https?:\/\/)?open\.spotify\.com\/(?:[a-z-]+\/)?playlist\/|spotify:playlist:)([A-Za-z0-9]{22})/)
        return m ? m[1] : ""
    }
    property var    pinCandidate: null   // { id, uri, name, image }
    property string pinState:     ""     // "", "loading", "error", "pinning"

    property var    upNext:     []   // [{ uri, name, artists, album, duration, image }]
    property string contextUri: ""   // what Soloist plays from, as of the last capture

    // The playing Spotify track's URI, to mark it in lists
    readonly property string nowUri: SpotifyLike.trackId !== "" ? "spotify:track:" + SpotifyLike.trackId : ""

    onRunningChanged: if (running) {
        if (root.playlists.length === 0) root.loadPlaylists()
        root.refreshQueue()
        captureTimer.restart()
    }
    onNowUriChanged: {
        queueTimer.restart()
        if (root.nowUri !== "") captureTimer.restart()
    }
    // private.json may be read after the tab opened
    onConfiguredChanged: if (running && root.playlists.length === 0) root.loadPlaylists()

    Connections {
        target: SpotifyLike
        function onSignedInChanged() {
            const areas = ["playlistsError", "tracksError", "artistError", "searchError"]
            const signedOut = areas.filter(a => root[a] === "noauth")
            if (!SpotifyLike.signedIn || signedOut.length === 0) return
            signedOut.forEach(a => root[a] = "")
            root.loadPlaylists()
            if (root.playlist) root.openPlaylist(root.playlist)
            if (root.artist) root.openArtist(root.artist)
            if (signedOut.includes("searchError") && root.query.trim() !== "") {
                root.resultsFor = ""
                root.setQuery(root.query)
            }
        }
    }

    // ── PLAYLISTS ─────────────────────────────────────────────────────────────
    function loadPlaylists() {
        if (!root.configured || root.playlistsLoading) return
        root.playlistsLoading = true
        root._run([root.likeScript, "playlists"], out => {
            root.playlistsLoading = false
            const res = root._parse(out, "playlistsError")
            if (Array.isArray(res)) root.playlists = res
        })
    }

    // Adds or refreshes one entry and keeps the order: Liked Songs, then by last
    // played (ties keep their place)
    function _upsert(entry) {
        const list = root.playlists.slice()
        const i = list.findIndex(p => p.id === entry.id)
        if (i >= 0) {
            // Your own playlists keep the Web API's details; only the times move
            list[i] = list[i].spotify ? Object.assign({}, list[i], entry)
                                      : Object.assign({}, list[i], { played: entry.played,
                                                                     playedAt: entry.playedAt ?? list[i].playedAt })
        } else {
            list.push(entry)
        }
        const keyed = list.map((p, n) => ({ p: p, n: n }))
        keyed.sort((a, b) => (a.p.id === "liked" ? -1 : 0) - (b.p.id === "liked" ? -1 : 0)
                             || (b.p.played ?? 0) - (a.p.played ?? 0) || a.n - b.n)
        root.playlists = keyed.map(k => k.p)
    }

    // Hides a playlist (not Liked Songs) or shows it again: the list changes at
    // once and goes back if the script refuses
    function hide(id)   { root._setHidden(id, true) }
    function unhide(id) { root._setHidden(id, false) }

    function _setHidden(id, hidden) {
        if (id === "liked") return
        const mark = h => root.playlists.map(p => {
            if (p.id !== id) return p
            const q = Object.assign({}, p)
            if (h) q.hidden = true
            else delete q.hidden
            return q
        })
        root.playlists = mark(hidden)
        root._run([root.likeScript, hidden ? "hide" : "unhide", id], out => {
            let res = null
            try { res = JSON.parse(out) } catch (e) {}
            if (res) return
            root.playlists = mark(!hidden)
            Toasts.show("󰐃", hidden ? "Couldn't hide the playlist" : "Couldn't show the playlist",
                        out.trim().replace(/^error: /, ""), false)
        })
    }

    // ── OPENED PLAYLIST / ALBUM ───────────────────────────────────────────────
    function _key(p) { return (p.kind === "album" ? "album:" : "playlist:") + p.id }

    function openPlaylist(p) {
        root.playlist = p
        root.artist = null
        root.filter = ""
        root.filtered.clear()
        root.tracks.clear()
        root.tracksError = ""
        root._tracksGen++
        const c = root._cache[root._key(p)]
        if (c) {
            root.tracks.append(c.items)
            root.total         = c.total
            root._nextOffset   = c.next
            root.unavailable   = c.unavailable
            root.cachedAt      = c.at
            root.tracksLoading = false
            return
        }
        root.total = 0
        root._nextOffset = 0
        root.unavailable = false
        root.cachedAt = 0
        root._fetchTracks(0, root.pageSize)
    }

    function closePlaylist() {
        root.playlist = null
        root.filter = ""
        root.filtered.clear()
        root.tracksLoading = false
        root._tracksGen++
    }

    function loadMore() {
        if (!root.playlist || root.tracksLoading || root.allLoaded) return
        root._fetchTracks(root._nextOffset, root.filter !== "" ? root.filterPage : root.pageSize)
    }

    function _fetchTracks(offset, count) {
        const p = root.playlist
        const key = root._key(p)
        const gen = root._tracksGen
        const cmd = p.kind === "album" ? [root.likeScript, "album", p.id]
                  : [root.likeScript, "tracks", p.id, String(offset), String(count)].concat(p.spotify ? ["--cached"] : [])
        root.tracksLoading = true
        root._run(cmd, out => {
            if (gen !== root._tracksGen) return
            root.tracksLoading = false
            // A failed page stops a filter's loading too (tracksError says why)
            const res = root._parse(out, "tracksError")
            if (!res) return
            const c = root._cache[key] ?? { items: [], total: 0, next: 0, unavailable: false, at: 0 }
            if (res.error === "unavailable") {
                // Not readable through the Web API: whatever `capture` stored
                const items = res.cached ?? []
                root.tracks.clear()
                root.tracks.append(items)
                c.items = items
                c.unavailable = root.unavailable = true
                c.at = root.cachedAt = res.at ?? 0
                c.total = root.total = items.length
            } else {
                const items = res.items ?? []
                root.tracks.append(items)
                c.items = c.items.concat(items)
                c.total = root.total = res.total ?? 0
                // Episodes and local files are dropped from a page, so count by
                // pages; an album comes whole in one answer
                c.next  = root._nextOffset = p.kind === "album" ? c.total : offset + count
                // An album answers with its own name and details
                if (p.kind === "album" && res.name)
                    root.playlist = Object.assign({}, p, { name: res.name, sub: res.sub, image: res.image || p.image })
            }
            const cache = root._cache
            cache[key] = c
            root._cache = cache
            if (root.filter !== "") {
                if (res.error === "unavailable") root._applyFilter()
                else root._filterInto(res.items ?? [], c.items.length - (res.items ?? []).length)
                root.loadMore()   // a filter searches every track
            }
        })
    }

    // ── FILTER ────────────────────────────────────────────────────────────────
    // Matches title, artists and album; Liked Songs loads its remaining pages
    // (500 at a time) while a filter is typed, the list filling in as they come
    function setFilter(text) {
        root.filter = text.trim()
        root._applyFilter()
        if (root.filter !== "") root.loadMore()
    }

    function _applyFilter() {
        root.filtered.clear()
        if (root.filter === "" || !root.playlist) return
        root._filterInto(root._cache[root._key(root.playlist)]?.items ?? [], 0)
    }

    // Appends the matches among `items` (a new page starting at track `base`), so
    // a list being scrolled doesn't jump
    function _filterInto(items, base) {
        const words = root.filter.toLowerCase().split(/\s+/)
        const out = []
        for (let i = 0; i < items.length; i++) {
            const t = items[i]
            const hay = (t.name + " " + t.artists + " " + t.album).toLowerCase()
            if (words.every(w => hay.includes(w))) out.push(Object.assign({ n: base + i + 1 }, t))
        }
        root.filtered.append(out)
    }

    // ── ARTIST ────────────────────────────────────────────────────────────────
    function openArtist(a) {
        root.artist = a
        root.playlist = null
        root.tracksLoading = false
        root._tracksGen++
        root.artistError = ""
        const cached = root._artistCache[a.id]
        root.artistData = cached ?? null
        if (cached) return
        root.artistLoading = true
        root._run([root.likeScript, "artist", a.id], out => {
            if (root.artist?.id !== a.id) return
            root.artistLoading = false
            const res = root._parse(out, "artistError")
            if (!res) return
            root.artistData = res
            if (res.error) return
            const cache = root._artistCache
            cache[a.id] = res
            root._artistCache = cache
        })
    }

    function closeArtist() { root.artist = null }

    // ── SEARCH ────────────────────────────────────────────────────────────────
    // Debounced; an answer for an older query is dropped
    function setQuery(q) {
        root.query = q
        if (q.trim() === "") {
            debounce.stop()
            root.searching = false
            return
        }
        root.searching = root.pinId === "" && q.trim() !== root.resultsFor
        debounce.restart()
    }

    Timer {
        id: debounce
        interval: root.debounceMs
        onTriggered: {
            const q = root.query.trim()
            if (root.pinId !== "") { root._preview(root.pinId); return }
            if (q === "" || q === root.resultsFor) { root.searching = false; return }
            root._run([root.likeScript, "search", q], out => {
                if (q !== root.query.trim()) return
                root.searching = false
                const res = root._parse(out, "searchError")
                if (!res) return
                root.results    = res
                root.resultsFor = q
            })
        }
    }

    // ── PIN A PLAYLIST ────────────────────────────────────────────────────────
    function _preview(id) {
        if (root.pinCandidate?.id === id) return
        root.pinCandidate = null
        root.pinState = "loading"
        root._run([root.likeScript, "preview", "spotify:playlist:" + id], out => {
            if (root.pinId !== id) return
            let res = null
            try { res = JSON.parse(out) } catch (e) {}
            root.pinCandidate = res
            root.pinState = res ? "" : "error"
        })
    }

    // Adds it to the grid; `done` runs once it is there
    function pin(done) {
        const c = root.pinCandidate
        // The candidate may still be the previous link's until its preview runs
        if (!c || c.id !== root.pinId || root.pinState === "pinning") return
        if (root.playlists.some(p => p.id === c.id)) { if (done) done(); return }
        root.pinState = "pinning"
        root._run([root.likeScript, "pin", c.uri], out => {
            root.pinState = ""
            let res = null
            try { res = JSON.parse(out) } catch (e) {}
            if (!res) {
                Toasts.show("󰐃", "Couldn't pin the playlist", out.trim().replace(/^error: /, ""), false)
                return
            }
            root._upsert(res)
            if (done) done()
        })
    }

    // ── CAPTURE ───────────────────────────────────────────────────────────────
    // Waits a moment after a track change so Soloist's queue has moved on
    Timer {
        id: captureTimer
        interval: 1500
        onTriggered: root.capture()
    }
    // "Up next" waits as long, until Soloist has popped the new track
    Timer {
        id: queueTimer
        interval: captureTimer.interval
        onTriggered: root.refreshQueue()
    }
    property bool _capturing:     false
    property bool _capturePending: false   // a track changed while one ran: run again after it

    function capture() {
        if (!root.configured) return
        if (root._capturing) { root._capturePending = true; return }
        root._capturing = true
        root._run([root.likeScript, "capture"], out => {
            root._capturing = false
            if (root._capturePending) {
                root._capturePending = false
                captureTimer.restart()
            }
            let res = null
            try { res = JSON.parse(out) } catch (e) {}
            if (!res) return
            root.contextUri = res.context ?? ""
            if (!res.entry) return
            if (root.playlists.length > 0) root._upsert(res.entry)
            // A captured list shown right now gets the new tracks
            const key = "playlist:" + res.entry.id
            const c = root._cache[key]
            if (c?.unavailable) {
                c.items = res.tracks
                c.total = res.tracks.length
                c.at = res.at
                const cache = root._cache
                cache[key] = c
                root._cache = cache
            }
            if (root.playlist && root._key(root.playlist) === key && root.unavailable) {
                root.tracks.clear()
                root.tracks.append(res.tracks)
                root.total = res.tracks.length
                root.cachedAt = res.at
                root._applyFilter()
            }
        })
    }

    // ── SOLOIST ───────────────────────────────────────────────────────────────
    // Soloist can start a track, album, playlist or artist, but not a track inside
    // a playlist: a track from a list plays on its own (then Spotify's autoplay)
    function play(uri, shuffle) {
        if (!uri) return
        root._run([root.apiScript, "play", uri].concat(shuffle ? ["--shuffle"] : []), out => {
            out = out.trim()
            if (out === "ok") return
            console.warn("SpotifyLibrary: play", uri, out)
            Toasts.show("󰓇", "Couldn't play", out.replace(/^error: /, ""), false)
        })
    }

    // A playlist's play button: the one playing pauses or resumes, any other starts anew
    function playOrToggle(entry) {
        if (root.playingFrom?.id === entry.id && Media.spotify?.canTogglePlaying) Media.spotify.togglePlaying()
        else root.play(entry.uri, false)
    }
    // Whether the playlists entry is the one playing right now (not paused)
    function isPlaying(entry) {
        return root.playingFrom?.id === entry.id && (Media.spotify?.isPlaying ?? false)
    }

    // Jumps to upNext[index] with Next, so the playing context goes on
    function playFromQueue(index) {
        if (index < 0) return
        root._run([root.apiScript, "skip", String(index + 1)], out => {
            out = out.trim()
            root.refreshQueue()
            if (out === "ok") return
            console.warn("SpotifyLibrary: skip", index + 1, out)
            Toasts.show("󰒭", "Couldn't skip", out.replace(/^error: /, ""), false)
        })
    }

    function refreshQueue() {
        if (!root.running) return
        root._run([root.apiScript, "queue", String(root.queueSize)], out => {
            let res = null
            try { res = JSON.parse(out) } catch (e) {}
            root.upNext = Array.isArray(res) ? res : []
        })
    }

    // ── PROCESSES ─────────────────────────────────────────────────────────────
    // stdout → parsed JSON, or null after recording the error in `area` (one of
    // the *Error properties)
    function _parse(out, area) {
        out = out.trim()
        if (out === "noauth") {
            root[area] = "noauth"
            SpotifyLike.signedIn = false
            return null
        }
        try {
            const res = JSON.parse(out)
            root[area] = ""
            return res
        } catch (e) {
            root[area] = out.replace(/^error: /, "") || "no answer"
            console.warn("SpotifyLibrary:", out)
            return null
        }
    }

    // One process per call; answers once the full stdout is in
    component Call: Process {
        id: call
        property var callback: null
        stdout: StdioCollector {
            onStreamFinished: {
                if (call.callback) call.callback(text)
                call.destroy()
            }
        }
    }
    Component { id: callComp; Call {} }

    function _run(cmd, callback) {
        const p = callComp.createObject(root, { command: cmd, callback: callback })
        p.running = true
    }
}
