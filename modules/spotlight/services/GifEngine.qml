import QtQuick
import Quickshell
import Quickshell.Io
import "../../../services" as Svc

// GifEngine — the reaction sticker library on Mercury (reactions service, contract in
// the reactions project's API.md). Empty query: Favourites / Recently used (frecency) /
// Recently added;
// typed query: CLIP search after a 250 ms debounce, with `loading` set meanwhile so the
// view shows skeleton tiles. Favourite and tag edits patch the shown stickers in place.
// Thumbnails are kept on disk by scripts/gif-cache; a sticker shows the server's copy
// until a later result set, so tiles on screen don't reload when their file lands.

Item {
    id: root

    readonly property string baseUrl:    Svc.Private.reactionsUrl.replace(/\/+$/, "")
    readonly property int    debounceMs: 250
    readonly property int    timeoutMs:  3000
    readonly property int    homeLimit:  40
    readonly property int    searchLimit: 40

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var    sections:       []      // [{ name, items, offset }], offset = index of the first tile in `flat`
    property var    flat:           []      // every tile in display order (a sticker can repeat across sections)
    property var    edited:         ({})    // id → sticker returned by a favourite/tag edit, read through sticker()
    property bool   loading:        false   // a search is pending: show skeleton tiles
    readonly property bool pending: loading || debounce.running   // `flat` still holds the previous query
    property bool   offline:        false   // the last request failed or timed out
    property string offlineReason:  ""      // why: "network" | "timeout" | "server" ("" with no baseUrl)
    property string offlineDetail:  ""      // for "server": "HTTP 500" plus the server's error message
    property bool   sessionExpired: false   // TikTok session on Mercury needs a new login
    property string lastSync:       ""
    property string query:          ""

    property int  _seq:          0          // drops answers to superseded requests
    property bool _healthChecked: false
    property var  _cached:        ({})      // id → true: shown from disk (read by the tiles)
    property var  _fresh:         ({})      // cached since the last result set, mutated in place
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache")
                                       + "/quickshell/reactions"

    signal updated()                        // new sections: the view resets its selection and scroll

    // private.json loads after start-up and may be edited while the error shows
    onBaseUrlChanged: if (root.offline) root.retry()

    Timer {
        id: debounce
        interval: root.debounceMs
        onTriggered: root._fetch()
    }

    // ── HTTP ──────────────────────────────────────────────────────────────────
    // done(ok, json, reason, detail): ok is false on a network error, timeout or HTTP error;
    // reason is then "network" (no connection, e.g. Tailscale down), "timeout" or "server"
    function _request(method, path, body, done) {
        const xhr   = new XMLHttpRequest()
        const timer = Qt.createQmlObject("import QtQuick; Timer {}", root)
        let finished = false
        function finish(ok, json, reason, detail) {
            if (finished) return
            finished = true
            timer.destroy()
            done(ok, json, reason, detail)
        }
        timer.interval = root.timeoutMs
        timer.triggered.connect(() => { finish(false, null, "timeout", ""); xhr.abort() })
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            if (xhr.status === 0) { finish(false, null, "network", ""); return }
            let json = null
            try { json = JSON.parse(xhr.responseText) } catch (e) {}
            if (xhr.status >= 200 && xhr.status < 300 && json !== null) { finish(true, json, "", ""); return }
            const msg = json && typeof json.error === "string" ? ": " + json.error.slice(0, 200)
                      : json === null && xhr.status >= 200 && xhr.status < 300 ? ": invalid JSON" : ""
            finish(false, json, "server", "HTTP " + xhr.status + msg)
        }
        xhr.open(method, root.baseUrl + path)
        if (body !== null) xhr.setRequestHeader("Content-Type", "application/json")
        timer.start()
        xhr.send(body !== null ? JSON.stringify(body) : null)
    }

    // Edits patch the stickers through this lookup, so the grid's delegates stay put
    function sticker(s) { return s ? (root.edited[s.id] ?? s) : null }
    function fileUrl(path) { return path ? root.baseUrl + path : "" }
    function usedUrl(id)   { return root.baseUrl + "/stickers/" + id + "/used" }
    function thumbUrl(s) {
        if (!s) return ""
        return root._cached[s.id] ? "file://" + root.cacheDir + "/" + s.id + ".webp" : root.fileUrl(s.thumb_url)
    }

    // ── DISK CACHE ────────────────────────────────────────────────────────────
    // At start the script prunes and lists the cache; then each result set is passed
    // whole, so it fetches what is missing and keeps the shown files from expiring
    property var _cacheQueue: []
    function _cacheShown() {
        if (root.baseUrl === "" || root.flat.length === 0) return
        root._cacheQueue = [...new Set(root.flat.map(s => s.id))]
        if (!cacheProc.running) root._runCache()
    }
    function _runCache() {
        cacheProc.command = [Quickshell.shellDir + "/scripts/gif-cache", root.baseUrl].concat(root._cacheQueue)
        root._cacheQueue = []
        cacheProc.running = true
    }
    // Ids found since the last result set start showing from disk with the next one
    function _takeFresh() {
        if (Object.keys(root._fresh).length === 0) return
        root._cached = Object.assign({}, root._cached, root._fresh)
        root._fresh  = ({})
    }

    // The selected sticker's GIF is fetched once the selection rests, so Enter copies
    // from disk; one download at a time, the newest selection waits for its turn
    property string _gifWanted: ""
    function prefetchGif(s) {
        root._gifWanted = s ? root.fileUrl(s.gif_url) : ""
        gifDelay.restart()
    }
    Timer {
        id: gifDelay
        interval: 400
        onTriggered: if (!gifProc.running && root._gifWanted !== "") root._runGif()
    }
    function _runGif() {
        gifProc.command = [Quickshell.shellDir + "/scripts/gif-copy", "--prefetch", root._gifWanted]
        root._gifWanted = ""
        gifProc.running = true
    }
    Process {
        id: gifProc
        onExited: if (root._gifWanted !== "" && !gifDelay.running) root._runGif()
    }

    Process {
        id: cacheProc
        command: [Quickshell.shellDir + "/scripts/gif-cache"]
        running: true
        stdout: SplitParser { onRead: (id) => root._fresh[id] = true }
        onExited: if (root._cacheQueue.length > 0) root._runCache()
    }

    // ── QUERY ─────────────────────────────────────────────────────────────────
    // Called on every edit; the empty query loads at once, a typed one after the debounce
    function request(q) {
        q = q.trim()
        if (!root._healthChecked) root.checkHealth()
        if (q === root.query && root.sections.length > 0 && !root.offline) return
        root.query = q
        root._seq++
        if (q === "") { debounce.stop(); root._fetch() }
        else debounce.restart()
    }

    function retry() {
        root._healthChecked = false
        root.checkHealth()
        root._fetch()
    }

    function _fetch() {
        const seq = ++root._seq
        const q   = root.query
        if (root.baseUrl === "") {
            root.offline = true; root.offlineReason = ""; root.offlineDetail = ""; root.loading = false; root._set([]); return
        }
        root.loading = q !== ""
        const path = q === "" ? "/home?limit=" + root.homeLimit
                              : "/search?q=" + encodeURIComponent(q) + "&limit=" + root.searchLimit
        root._request("GET", path, null, (ok, json, reason, detail) => {
            if (seq !== root._seq) return
            root.loading = false
            root.offline = !ok
            root.offlineReason = reason
            root.offlineDetail = detail
            if (!ok) { root._set([]); return }
            if (q === "")
                root._set([
                    { name: "Favourites",     items: json.favorites || [] },
                    { name: "Recently used",  items: json.frequent  || [] },
                    { name: "Recently added", items: json.recent    || [] }
                ])
            else
                root._set([{ name: "Results for “" + q + "”", items: json.results || [] }])
        })
    }

    function checkHealth() {
        if (root.baseUrl === "") return
        root._healthChecked = true
        root._request("GET", "/health", null, (ok, json) => {
            if (!ok) return
            root.sessionExpired = json.session === "expired"
            root.lastSync       = json.last_sync || ""
        })
    }

    function _set(secs) {
        const flat = []
        const out  = []
        for (const s of secs) {
            if (s.items.length === 0) continue
            out.push({ name: s.name, items: s.items, offset: flat.length })
            for (const it of s.items) flat.push(it)
        }
        root._takeFresh()
        root.sections = out
        root.flat     = flat
        root.edited   = ({})
        root.updated()
        root._cacheShown()
    }

    // ── EDITS ─────────────────────────────────────────────────────────────────
    // Every copy of the sticker on screen follows the patch
    function _patch(sticker) {
        const e = Object.assign({}, root.edited)
        e[sticker.id] = sticker
        root.edited = e
    }

    // Shown at once, so quick edits build on each other; the server's answer to the
    // newest edit wins, a failed one puts the previous state back
    property var _editSeq: ({})
    function _edit(s, change, what, body) {
        const before = root.sticker(s)
        const n = (root._editSeq[s.id] ?? 0) + 1
        root._editSeq[s.id] = n
        root._patch(Object.assign({}, before, change))
        root._request("PUT", "/stickers/" + s.id + "/" + what, body, (ok, json) => {
            if (root._editSeq[s.id] === n) root._patch(ok ? json : before)
        })
    }

    function setFavorite(s, fav) { root._edit(s, { favorite: fav }, "favorite", { favorite: fav }) }
    function setTags(s, tags)    { root._edit(s, { tags: tags },    "tags",     { tags: tags }) }

    // Hides the sticker for good on the server, then drops every copy of it from the view
    function remove(s, done) {
        root._request("DELETE", "/stickers/" + s.id, null, (ok) => {
            if (!ok) return
            Quickshell.execDetached(["rm", "-f", root.cacheDir + "/" + s.id + ".webp", root.cacheDir + "/" + s.id + ".gif"])
            delete root._fresh[s.id]
            const flat = []
            const out  = []
            for (const sec of root.sections) {
                const items = sec.items.filter(it => it.id !== s.id)
                if (items.length === 0) continue
                out.push({ name: sec.name, items: items, offset: flat.length })
                for (const it of items) flat.push(it)
            }
            root.sections = out
            root.flat     = flat
            done()
        })
    }

    // ── LIFECYCLE ─────────────────────────────────────────────────────────────
    // Spotlight opened: the next request re-checks the session and reloads
    function reset() {
        debounce.stop()
        root._seq++
        root._healthChecked = false
        root.query    = ""
        root.loading  = false
        root.offline  = false
        root.sections = []
        root.flat     = []
        root.edited   = ({})
    }
}
