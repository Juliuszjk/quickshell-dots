pragma Singleton
import QtQuick
import Quickshell

// Lyrics — synced lyrics from lrclib.net for the Media tab, standing in for
// Caelestia's C++ lyrics service. setTrack() looks the track up (exact match
// first, then a search), parses the LRC timestamps and caches the result for
// the session. Plain (unsynced) lyrics are kept too, without times. Server errors
// (lrclib answers 503 when busy) aren't cached; the lookup is retried a few times.

Singleton {
    id: root

    readonly property string api: "https://lrclib.net/api/"
    readonly property int    retries:    3
    readonly property int    retryDelay: 4000

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool   loading:   false
    property bool   failed:    false  // lrclib unreachable or busy
    property var    lines:     []     // strings
    property var    times:     []     // seconds per line; empty for plain lyrics
    property string source:    ""     // "synced" / "plain" / ""
    property var    candidate: null   // { title, artist, album } of the match
    property real   offset:    0      // seconds added to the player position

    readonly property bool hasLyrics: lines.length > 0
    readonly property bool synced:    times.length > 0

    property string _key:   ""
    property var    _track: ({})
    property int    _tries: 0
    property var    _cache: ({})

    // ── PUBLIC API ────────────────────────────────────────────────────────────
    function setTrack(artist, title, album, length) {
        const key = [artist, title].join("\u0001")
        if (!title || (key === root._key && !root.failed)) return
        root._key   = key
        root._track = { artist: artist, title: title, album: album, length: length }
        root._tries = 0
        if (root._cache[key]) { root._apply(root._cache[key]); return }
        root._apply(null)
        root._lookup(key)
    }

    function _lookup(key) {
        const t = root._track
        root.loading = true
        root.failed  = false
        const q = "artist_name=" + encodeURIComponent(t.artist || "") + "&track_name=" + encodeURIComponent(t.title)
                + (t.album ? "&album_name=" + encodeURIComponent(t.album) : "")
                + (t.length > 0 && t.length < 1e6 ? "&duration=" + Math.round(t.length) : "")
        root._get("get?" + q, key, res => {
            if (res && (res.syncedLyrics || res.plainLyrics)) return root._finish(key, res)
            // No exact match: the best search hit, synced ones first
            const sq = "track_name=" + encodeURIComponent(t.title) + "&artist_name=" + encodeURIComponent(t.artist || "")
            root._get("search?" + sq, key, list => {
                const hits = Array.isArray(list) ? list : []
                root._finish(key, hits.find(h => h.syncedLyrics) || hits.find(h => h.plainLyrics) || null)
            })
        })
    }

    Timer {
        id: retryTimer
        interval: root.retryDelay
        onTriggered: if (root.failed && root._tries < root.retries) { root._tries++; root._lookup(root._key) }
    }

    function clearTrack() {
        root._key = ""
        root._apply(null)
    }

    // Index of the line being sung at `position` seconds, -1 before the first
    function indexForTime(position) {
        const t = position + root.offset
        let lo = 0, hi = root.times.length - 1, idx = -1
        while (lo <= hi) {
            const mid = (lo + hi) >> 1
            if (root.times[mid] <= t) { idx = mid; lo = mid + 1 } else hi = mid - 1
        }
        return idx
    }

    function timeForIndex(i) { return Math.max(0, (root.times[i] ?? 0) - root.offset) }

    // ── INTERNALS ─────────────────────────────────────────────────────────────
    function _get(path, key, done) {
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || key !== root._key) return
            // 404 means "not found" and is an answer; anything else is a failure
            if (xhr.status !== 200 && xhr.status !== 404) {
                root.loading = false
                root.failed  = true
                retryTimer.restart()
                return
            }
            let res = null
            if (xhr.status === 200) try { res = JSON.parse(xhr.responseText) } catch (e) {}
            done(res)
        }
        xhr.open("GET", root.api + path)
        xhr.send()
    }

    function _finish(key, res) {
        const parsed = { lines: [], times: [], source: "", candidate: null }
        if (res) {
            parsed.candidate = { title: res.trackName, artist: res.artistName, album: res.albumName }
            if (res.syncedLyrics) {
                // "[01:23.45] text"
                for (const l of res.syncedLyrics.split("\n")) {
                    const m = l.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s?(.*)$/)
                    if (!m) continue
                    parsed.times.push(Number(m[1]) * 60 + Number(m[2]))
                    parsed.lines.push(m[3])
                }
                parsed.source = "synced"
            } else if (res.plainLyrics) {
                parsed.lines  = res.plainLyrics.split("\n")
                parsed.source = "plain"
            }
        }
        const cache = root._cache
        cache[key] = parsed
        root._cache = cache
        if (key === root._key) root._apply(parsed)
    }

    function _apply(p) {
        root.loading   = false
        root.failed    = false
        root.lines     = p ? p.lines : []
        root.times     = p ? p.times : []
        root.source    = p ? p.source : ""
        root.candidate = p ? p.candidate : null
    }
}
