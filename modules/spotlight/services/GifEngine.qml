import QtQuick
import "../../../services" as Svc

// GifEngine — the reaction sticker library on Mercury (reactions service, contract in
// the reactions project's API.md). Empty query: Favourites / Frequent / Recently added;
// typed query: CLIP search after a 250 ms debounce, with `loading` set meanwhile so the
// view shows skeleton tiles. Favourite and tag edits patch the shown stickers in place.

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
    property bool   sessionExpired: false   // TikTok session on Mercury needs a new login
    property string lastSync:       ""
    property string query:          ""

    property int  _seq:          0          // drops answers to superseded requests
    property bool _healthChecked: false

    signal updated()                        // new sections: the view resets its selection and scroll

    // private.json loads after start-up and may be edited while the error shows
    onBaseUrlChanged: if (root.offline) root.retry()

    Timer {
        id: debounce
        interval: root.debounceMs
        onTriggered: root._fetch()
    }

    // ── HTTP ──────────────────────────────────────────────────────────────────
    // done(ok, json): ok is false on a network error, timeout or HTTP error
    function _request(method, path, body, done) {
        const xhr   = new XMLHttpRequest()
        const timer = Qt.createQmlObject("import QtQuick; Timer {}", root)
        let finished = false
        function finish(ok, json) {
            if (finished) return
            finished = true
            timer.destroy()
            done(ok, json)
        }
        timer.interval = root.timeoutMs
        timer.triggered.connect(() => { xhr.abort(); finish(false, null) })
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            let json = null
            try { json = JSON.parse(xhr.responseText) } catch (e) {}
            finish(xhr.status >= 200 && xhr.status < 300 && json !== null, json)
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
        if (root.baseUrl === "") { root.offline = true; root.loading = false; root._set([]); return }
        root.loading = q !== ""
        const path = q === "" ? "/home?limit=" + root.homeLimit
                              : "/search?q=" + encodeURIComponent(q) + "&limit=" + root.searchLimit
        root._request("GET", path, null, (ok, json) => {
            if (seq !== root._seq) return
            root.loading = false
            root.offline = !ok
            if (!ok) { root._set([]); return }
            if (q === "")
                root._set([
                    { name: "Favourites",     items: json.favorites || [] },
                    { name: "Frequent",       items: json.frequent  || [] },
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
        root.sections = out
        root.flat     = flat
        root.edited   = ({})
        root.updated()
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
