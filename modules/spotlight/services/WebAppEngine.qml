import QtQuick
import Quickshell
import Quickshell.Io

// WebAppEngine — the web app mode: a typed URL opens through launch-webapp, and
// earlier URLs come back from ~/.cache/quickshell/spotlight_webapps.json
// ({ url: last opened, ms }), newest first.

Item {
    id: root

    readonly property string historyFile: Quickshell.env("HOME") + "/.cache/quickshell/spotlight_webapps.json"
    readonly property int    keep:        30
    readonly property var    urlRe:       /^(https?:\/\/)?[\w-]+(\.[\w-]+)+(:\d+)?(\/\S*)?$/

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var history: ({})

    FileView {
        id: historyView
        path:        root.historyFile
        printErrors: false
        onLoaded: {
            try   { root.history = JSON.parse(text()) || {} }
            catch (e) { root.history = {} }
        }
    }

    function normalize(url) { return /^https?:\/\//.test(url) ? url : "https://" + url }
    function label(url)     { return url.replace(/^https?:\/\//, "").replace(/\/$/, "") }

    function add(url) {
        const h = Object.assign({}, root.history)
        h[url] = Date.now()
        const urls = Object.keys(h).sort((a, b) => h[b] - h[a])
        for (const old of urls.slice(root.keep)) delete h[old]
        root.history = h
        historyView.setText(JSON.stringify(h))
    }

    // ── SEARCH ────────────────────────────────────────────────────────────────
    function search(query) {
        const q   = query.trim()
        const row = url => ({ name: root.label(url), iconText: "󰖟", action: "webapp:" + url, type: "tool" })
        const typed = q !== "" && root.urlRe.test(q) ? root.normalize(q) : ""
        const past = Object.keys(root.history)
            .sort((a, b) => root.history[b] - root.history[a])
            .filter(url => url !== typed && root.label(url).toLowerCase().includes(q.toLowerCase()))
        return (typed ? [typed] : []).concat(past).map(row)
    }
}
