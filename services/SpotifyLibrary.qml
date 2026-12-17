pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// SpotifyLibrary — the Media tab's Spotify side: your playlists (with the
// Spotify-made ones you played or pinned, e.g. Discover Weekly; any of them can
// be hidden), the recently played ones and the one playing, an opened
// playlist's or album's tracks (100 per page, more on demand, all of them while
// a filter is typed), an artist's popular tracks and albums, search, Soloist's
// "up next" queue (a track in it can be jumped to, one can be added), playing a
// URI or a track inside its playlist / album, the Spotify Connect devices
// (playback can move between them) and whether Soloist answers at all. Runs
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
    property string devicesError:   ""

    // [{ id, uri, name, sub, count, image, played, playedAt, spotify, other?, hidden? }]:
    // Liked Songs first, then by `played` (last played or pinned, epoch s);
    // `playedAt` is the last play alone (0 = never), `spotify` marks the
    // Spotify-made ones (Made for you), `other` another user's playlist played
    // from search (Recently played only), hidden ones stay in the list. Played
    // albums and artists come after them as { kind: "album" | "artist", id,
    // uri, name, sub, image, played, playedAt } (Recently played only).
    property var  playlists:        []
    property bool playlistsLoading: false
    property real playlistsAt:      0        // when they were loaded (ms)
    readonly property int recentSize: 6
    readonly property int staleMs:    5 * 60 * 1000   // the tab reloads older playlists when opened

    // Up to recentSize played, not hidden playlists (Liked Songs too), albums
    // and artists, last played first
    readonly property var recent: root.playlists
        .filter(p => !p.hidden && (p.playedAt ?? 0) > 0)
        .sort((a, b) => b.playedAt - a.playedAt)
        .slice(0, root.recentSize)
    // The playlists entry Soloist plays from, else one built from Soloist's own
    // name for a playlist, album or artist context (a lone track has none), or null
    readonly property var playingFrom: root.contextUri === "" ? null
        : (root.playlists.find(p => p.uri === root.contextUri)
           ?? (["playlist", "album", "artist"].includes(root.contextKind) && root.contextName !== ""
               ? { kind: root.contextKind, uri: root.contextUri, id: root.contextUri.split(":").pop(),
                   name: root.contextName, image: "" }
               : null))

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
    property string contextUri:  ""   // what Soloist plays from, as of the last capture
    property string contextName: ""   // Soloist's name for it
    property string contextKind: ""   // "playlist", "album", "artist", "track"…

    // Spotify Connect devices ({ id, name, type, active, soloist }, Soloist
    // first; its id is "" while Spotify doesn't list it), loaded on request
    property var  devices:        []
    property bool devicesLoading: false

    // Soloist's service is stopped or its WebSocket doesn't answer (seen by
    // any soloist-api call); while the tab shows it, it is asked again every
    // few seconds. `soloistState` is systemd's word for the service.
    property bool   soloistDown:       false
    property string soloistState:      ""
    property bool   restartingSoloist: false

    // The playing Spotify track's URI, to mark it in lists
    readonly property string nowUri: SpotifyLike.trackId !== "" ? "spotify:track:" + SpotifyLike.trackId : ""

    onRunningChanged: if (running) {
        // Changes made elsewhere (a new playlist, plays on the phone) come in
        // when the tab opens; the old list stays up meanwhile
        if (root.playlists.length === 0 || Date.now() - root.playlistsAt > root.staleMs) root.loadPlaylists()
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
        // The Now Playing heart unliked a track: it leaves Liked Songs as a row's would
        function onLikedSaved(id, on) {
            if (on) root._addLiked("spotify:track:" + id)
            else root._dropLiked("spotify:track:" + id)
            root.likedChanged()
        }
        // The Now Playing heart's state goes to the rows
        function onLikedChanged() { root._syncNowLiked() }
        function onKnownChanged() { root._syncNowLiked() }
        function onSignedInChanged() {
            if (SpotifyLike.signedIn) likedAsk.restart()   // rows that asked while signed out
            const areas = ["playlistsError", "tracksError", "artistError", "searchError", "devicesError"]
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
            if (!Array.isArray(res)) return
            root.playlists = res
            root.playlistsAt = Date.now()
            // Lists that may have changed are read again when opened; captured
            // ones (Spotify-made) only change through capture, and the one shown
            // keeps its pages (playing, filtering and paging read them)
            const cache = root._cache
            const shown = root.playlist ? root._key(root.playlist) : ""
            for (const key of Object.keys(cache))
                if (key.startsWith("playlist:") && key !== shown && !cache[key].unavailable) delete cache[key]
            root._cache = cache
        })
    }

    // The heart changed Liked Songs: its list (unless it's the one shown, which
    // would lose its paging) and count are read again
    function likedChanged() {
        if (root.playlist?.id !== "liked") {
            const cache = root._cache
            delete cache["playlist:liked"]
            root._cache = cache
        }
        root.playlistsAt = 0
    }

    // ── LIKED TRACKS ──────────────────────────────────────────────────────────
    // uri → true / false for the track rows shown, asked in batches as rows
    // appear (40 per Web API call) and kept for the session; the Now Playing
    // heart (SpotifyLike) and the rows' hearts follow each other
    property var  likedMap: ({})
    property var  _likedWanted: ({})
    property bool _likedAsking: false

    // A row asks for its track; unknown ones are gathered for a moment
    function wantLiked(uri) {
        if (!uri.startsWith("spotify:track:") || uri in root.likedMap) return
        root._likedWanted[uri] = true
        likedAsk.restart()
    }
    Timer {
        id: likedAsk
        interval: 150
        onTriggered: root._askLiked()
    }
    function _askLiked() {
        if (!root.configured || !SpotifyLike.signedIn) return
        if (root._likedAsking) { likedAsk.restart(); return }
        const uris = Object.keys(root._likedWanted).filter(u => !(u in root.likedMap)).slice(0, 400)
        if (uris.length === 0) return
        uris.forEach(u => delete root._likedWanted[u])
        root._likedAsking = true
        root._run([root.likeScript, "contains", uris.join(",")], out => {
            root._likedAsking = false
            out = out.trim()
            let res = null
            try { res = JSON.parse(out) } catch (e) {}
            if (!res) {
                // Asked again on the next row or sign-in, not in a loop
                uris.forEach(u => root._likedWanted[u] = true)
                if (out === "noauth") SpotifyLike.signedIn = false
                return
            }
            root._setLikedMap(res)
            if (Object.keys(root._likedWanted).length > 0) likedAsk.restart()
        })
    }
    function _setLikedMap(changes) {
        root.likedMap = Object.assign({}, root.likedMap, changes)
    }

    // A row's heart: flips at once, reverts when Spotify refuses
    function setLiked(uri, on) {
        const id = uri.split(":").pop()
        const change = {}
        change[uri] = on
        root._setLikedMap(change)
        if (uri === root.nowUri) { SpotifyLike.liked = on; SpotifyLike.known = true }
        root._run([root.likeScript, on ? "save" : "remove", id], out => {
            out = out.trim()
            if (out === String(on)) {
                if (on) root._addLiked(uri)
                else root._dropLiked(uri)
                root.likedChanged()
                return
            }
            change[uri] = !on
            root._setLikedMap(change)
            if (uri === root.nowUri) SpotifyLike.liked = !on
            if (out === "noauth") SpotifyLike.signedIn = false
            Toasts.show("󰋕", on ? "Couldn't like the song" : "Couldn't remove the song",
                        out === "noauth" ? "Sign in to Spotify again" : out.replace(/^error: /, ""), false)
        })
    }

    // An unliked track leaves the Liked Songs list (shown or cached)
    function _dropLiked(uri) {
        const c = root._cache["playlist:liked"]
        if (c) {
            const i = c.items.findIndex(t => t.uri === uri)
            if (i >= 0) {
                c.items.splice(i, 1)
                c.total = Math.max(0, c.total - 1)
                c.next = Math.max(0, c.next - 1)   // the pages after it moved up by one
            }
        }
        if (root.playlist?.id !== "liked") return
        for (let i = 0; i < root.tracks.count; i++) {
            if (root.tracks.get(i).uri !== uri) continue
            root.tracks.remove(i)
            root.total = Math.max(0, root.total - 1)
            root._nextOffset = Math.max(0, root._nextOffset - 1)
            // The header's count follows (the playlists reload brings the rest)
            root._syncLikedCount()
            break
        }
        root._applyFilter()
    }

    // A new like goes to the top of Liked Songs on Spotify's side. A list that
    // stays cached (shown, or opened before the save came back) would never get
    // it, so its row is read back and put first
    function _addLiked(uri) {
        const c = root._cache["playlist:liked"]
        if (!c || c.items.some(t => t.uri === uri)) return
        // A few rows, as another like may land on top first
        root._run([root.likeScript, "tracks", "liked", "0", "10"], out => {
            let res = null
            try { res = JSON.parse(out) } catch (e) {}
            const t = (res?.items ?? []).find(x => x.uri === uri)
            if (!t || root._cache["playlist:liked"] !== c || c.items.some(x => x.uri === uri)) return
            c.items.unshift(t)
            c.total += 1
            c.next  += 1
            if (root.playlist?.id !== "liked") return
            root.tracks.insert(0, t)
            root.total = c.total
            root._nextOffset = c.next
            root._syncLikedCount()
            root._applyFilter()
        })
    }

    // Liked Songs' header comes from the playlists entry, which is read again
    // only when the tab opens; the list's own total is the current one
    function _syncLikedCount() {
        if (root.playlist?.id !== "liked" || root.playlist.count === root.total) return
        root.playlist = Object.assign({}, root.playlist, { count: root.total, sub: root.total + " songs" })
    }

    function _syncNowLiked() {
        if (!SpotifyLike.known || root.nowUri === "" || root.likedMap[root.nowUri] === SpotifyLike.liked) return
        const change = {}
        change[root.nowUri] = SpotifyLike.liked
        root._setLikedMap(change)
    }

    // Adds or refreshes one entry and keeps the order: Liked Songs, then by last
    // played (ties keep their place); another edition of a played album (same
    // name and artist) gives way to it
    function _upsert(entry) {
        const same = p => p.kind === "album" && entry.kind === "album" && p.uri !== entry.uri && !!entry.artist
                          && p.name === entry.name && p.artist === entry.artist
        const list = root.playlists.filter(p => !same(p))
        const i = list.findIndex(p => p.id === entry.id && (p.kind ?? "") === (entry.kind ?? ""))
        if (i >= 0) {
            // Your own playlists keep the Web API's details; only the times move
            list[i] = list[i].spotify || list[i].other || list[i].kind ? Object.assign({}, list[i], entry)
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
            if (c.details) root.playlist = Object.assign({}, p, c.details)
            root.tracks.append(c.items)
            root.total         = c.total
            root._nextOffset   = c.next
            root.unavailable   = c.unavailable
            root.cachedAt      = c.at
            root.tracksLoading = false
            root._syncLikedCount()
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
                let items = res.items ?? []
                // A like during this fetch moved the page down by one: Liked
                // Songs has no repeats, so a row already listed is that shift
                if (p.id === "liked") items = res.items = items.filter(t => !c.items.some(x => x.uri === t.uri))
                // Everything in Liked Songs is liked: no need to ask
                if (p.id === "liked") {
                    const known = {}
                    items.forEach(t => known[t.uri] = true)
                    root._setLikedMap(known)
                }
                root.tracks.append(items)
                c.items = c.items.concat(items)
                c.total = root.total = res.total ?? 0
                root._syncLikedCount()
                // Episodes and local files are dropped from a page, so count by
                // pages; an album comes whole in one answer
                c.next  = root._nextOffset = p.kind === "album" ? c.total : offset + count
                // An album answers with its own name and details
                if (p.kind === "album" && res.name) {
                    c.details = { name: res.name, sub: res.sub, image: res.image || p.image }
                    root.playlist = Object.assign({}, p, c.details)
                }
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
        // An earlier artist's answer still on its way is dropped
        root.artistLoading = !cached
        if (cached) return
        root._run([root.likeScript, "artist", a.id], out => {
            if (root.artist?.id !== a.id) {
                if (!root.artist) root.artistLoading = false
                return
            }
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
        onTriggered: { root.refreshQueue(); root.pollPlayer() }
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
            root.contextUri  = res.context ?? ""
            root.contextName = res.name ?? ""
            root.contextKind = res.kind ?? ""
            if (!res.entry) return
            if (root.playlists.length > 0) root._upsert(res.entry)
            if (res.entry.kind) return   // an album or artist: no captured tracks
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
    // Soloist can start a track, album, playlist or artist; a lone track then
    // goes on with Spotify's autoplay
    function play(uri, shuffle) {
        if (!uri) return
        root._run([root.apiScript, "play", uri].concat(shuffle ? ["--shuffle"] : []), out => {
            out = out.trim()
            if (out === "ok") { root._played(uri); return }
            if (root._soloistFailed(out)) return
            console.warn("SpotifyLibrary: play", uri, out)
            Toasts.show("󰓇", "Couldn't play", out.replace(/^error: /, ""), false)
        })
    }

    // Plays track `index` of the opened playlist or album inside it, so the
    // ones after it follow. Soloist's play can't start a list at a track, so
    // this goes through the Web API aimed at Soloist; when that fails (e.g. a
    // Spotify-made playlist the Web API refuses) the track plays alone.
    readonly property int listCap: 500   // tracks handed over when Liked Songs won't load as a context
    function playAt(index) {
        const p = root.playlist
        const items = p ? (root._cache[root._key(p)]?.items ?? []) : []
        const t = items[index]
        if (!t) return
        const cmd = [root.likeScript, "play-at", p.uri, t.uri]
        // A track listed twice is picked by its place; a captured list's
        // places aren't the playlist's
        if (!root.unavailable && items.findIndex(x => x.uri === t.uri) !== index)
            cmd.push("--position", String(index))
        if (p.id === "liked")
            cmd.push("--uris", items.slice(index, index + root.listCap).map(x => x.uri).join(","))
        root._run(cmd, out => {
            out = out.trim()
            if (out === "ok") { root._played(p.uri); return }
            if (out === "noauth") SpotifyLike.signedIn = false
            console.warn("SpotifyLibrary: play-at", t.uri, out)
            root.play(t.uri, false)
        })
    }

    // Soloist's own queue while it plays, the Web API's (the active device's)
    // otherwise. Neither can put a track first ("play next"): Soloist has no
    // such command and the Web API only appends.
    function addToQueue(uri) {
        if (!uri) return
        const failed = out => {
            console.warn("SpotifyLibrary: queue", uri, out)
            Toasts.show("󰐒", "Couldn't add to the queue", out.replace(/^error: /, ""), false)
        }
        root._run([root.apiScript, "queue-add", uri], out => {
            out = out.trim()
            if (out === "ok") { root.refreshQueue(); return }
            if (out !== "error: inactive") { if (!root._soloistFailed(out)) failed(out); return }
            root._run([root.likeScript, "queue-add", uri], res => {
                res = res.trim()
                if (res === "noauth") SpotifyLike.signedIn = false
                if (res !== "ok") failed(res === "noauth" ? "Sign in to Spotify again" : res)
            })
        })
    }

    // A playlist's play button: the one playing pauses or resumes, any other starts anew
    function playOrToggle(entry) {
        if (root.contextUri === entry.uri && Media.spotify?.canTogglePlaying) Media.spotify.togglePlaying()
        else root.play(entry.uri, false)
    }
    // Whether the playlists entry is the one playing right now (not paused)
    function isPlaying(entry) {
        return root.contextUri === entry.uri && (Media.spotify?.isPlaying ?? false)
    }

    // Something new started from `uri`: "Playing from" and Up next show it at
    // once (Soloist confirmed the play), the capture names it and stores its
    // tracks a moment later, and both look again once Soloist's queue is full;
    // all of it even when its first track is the one already playing
    function _played(uri) {
        const opened = [root.playlist, root.artist].find(x => x?.uri === uri)
        root.contextUri  = uri
        root.contextName = opened?.name ?? ""
        root.contextKind = uri.split(":")[1] ?? ""
        root.refreshQueue()
        captureTimer.restart()
        queueTimer.restart()
    }

    // Jumps to upNext[index] with Next, so the playing context goes on. The
    // row's URI goes along, so a queue that moved since it was shown
    // still lands on that track
    function playFromQueue(index) {
        if (index < 0) return
        const t = root.upNext[index]
        root._run([root.apiScript, "skip", String(index + 1)].concat(t?.uri ? [t.uri] : []), out => {
            out = out.trim()
            root.refreshQueue()
            if (out === "ok" || root._soloistFailed(out)) return
            console.warn("SpotifyLibrary: skip", index + 1, out)
            Toasts.show("󰒭", "Couldn't skip", out.replace(/^error: /, ""), false)
        })
    }

    property int _queueGen: 0   // an answer older than the last asked is dropped
    function refreshQueue() {
        if (!root.running) return
        const gen = ++root._queueGen
        root._run([root.apiScript, "queue", String(root.queueSize)], out => {
            if (gen !== root._queueGen) return
            let res = null
            try { res = JSON.parse(out) } catch (e) {}
            root.upNext = Array.isArray(res) ? res : []
            if (Array.isArray(res)) root.soloistDown = false
            else root._soloistFailed(out.trim())
        })
    }

    // ── DEVICES ───────────────────────────────────────────────────────────────
    function loadDevices() {
        if (!root.configured || root.devicesLoading) return
        root.devicesLoading = true
        root._run([root.likeScript, "devices"], out => {
            root.devicesLoading = false
            const res = root._parse(out, "devicesError")
            if (Array.isArray(res)) root.devices = res
        })
    }

    // ── PLAYING ELSEWHERE ─────────────────────────────────────────────────────
    // The active Connect device when it isn't Soloist ({ name, type }), else
    // null. Asked every 10 s while the tab shows, and soon after a track change
    // or a transfer; nothing runs while it's hidden.
    property var    remoteDevice: null
    property string soloistName:  ""   // Soloist's Connect name, asked once
    property bool   _polling:     false

    Timer {
        interval: 10000
        repeat:   true
        triggeredOnStart: true
        running:  root.running && root.configured && SpotifyLike.signedIn
        onTriggered: root.pollPlayer()
    }

    function pollPlayer() {
        if (!root.running || !root.configured || root._polling) return
        root._polling = true
        if (root.soloistName === "") {
            root._run([root.apiScript, "device"], out => {
                let res = null
                try { res = JSON.parse(out) } catch (e) {}
                root.soloistName = res?.name ?? ""
                root._askPlayer()
            })
        } else {
            root._askPlayer()
        }
    }
    function _askPlayer() {
        root._run([root.likeScript, "player"], out => {
            root._polling = false
            out = out.trim()
            if (out === "noauth") { SpotifyLike.signedIn = false; return }
            let res = null
            try { res = JSON.parse(out) } catch (e) { return }
            root.remoteDevice = res?.name && res.name !== root.soloistName ? { name: res.name, type: res.type ?? "" } : null
        })
    }

    // Moves playback there, keeping play / pause; Soloist takes it over itself,
    // which works even while Spotify leaves it out of the list
    function transfer(d) {
        if (!d || d.active) return
        const cmd = d.soloist ? [root.apiScript, "activate"] : [root.likeScript, "transfer", d.id]
        root._run(cmd, out => {
            out = out.trim()
            if (out === "ok") {
                root.devices = root.devices.map(x => Object.assign({}, x, { active: x.id === d.id && x.name === d.name }))
                root.remoteDevice = d.soloist ? null : { name: d.name, type: d.type }
                queueTimer.restart()
                return
            }
            if (out === "noauth") SpotifyLike.signedIn = false
            console.warn("SpotifyLibrary: transfer", d.name, out)
            Toasts.show("󰓃", "Couldn't switch to " + d.name, out === "noauth" ? "Sign in to Spotify again"
                                                                         : out.replace(/^error: /, ""), false)
        })
    }

    // ── SOLOIST HEALTH ────────────────────────────────────────────────────────
    // Whether a soloist-api answer means Soloist itself is gone (not running,
    // unreachable, silent); marks it down and asks systemd how the service is
    function _soloistFailed(out) {
        if (!/^error: soloist (is not running|unreachable|did not answer|connection failed)/.test(out)) return false
        root.soloistDown = true
        root._run(["systemctl", "--user", "is-active", "soloist"], st => root.soloistState = st.trim())
        return true
    }

    Timer {
        interval: 5000
        repeat:   true
        running:  root.running && root.soloistDown && !root.restartingSoloist
        onTriggered: root.refreshQueue()
    }

    // The player appearing or going away is the moment to look again
    Connections {
        target: Media
        function onSpotifyChanged() { if (root.running) queueTimer.restart() }
    }
    // Shuffle and repeat reorder Soloist's queue
    Connections {
        target: Media.spotify
        function onShuffleChanged()   { if (root.running) queueTimer.restart() }
        function onLoopStateChanged() { if (root.running) queueTimer.restart() }
    }

    function restartSoloist() {
        if (root.restartingSoloist) return
        root.restartingSoloist = true
        root.soloistState = "activating"
        restartProc.running = true
    }

    // Waits for the start to finish (Soloist's unit waits for the network and
    // the login, up to two minutes)
    Process {
        id: restartProc
        command: ["systemctl", "--user", "restart", "soloist"]
        stderr: StdioCollector { id: restartErr }
        onExited: (code) => {
            root.restartingSoloist = false
            if (code !== 0) {
                Toasts.show("󰓄", "Couldn't restart Soloist", restartErr.text.trim(), false)
                root._run(["systemctl", "--user", "is-active", "soloist"], st => root.soloistState = st.trim())
            }
            root.refreshQueue()
        }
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
