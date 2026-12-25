import QtQuick
import Quickshell.Io
import Quickshell

// EmojiEngine — loads emoji + math symbol data from CSV files and provides search.
// Results are sorted by usage frequency (most recently used first).
// Data files: assets/emoji-data/emoji.csv and math.csv ("symbol description" lines);
// use counts live in ~/.cache/quickshell/spotlight_emoji_usage.json ({ symbol: count }).

Item {
    id: root

    readonly property string usageFile: Quickshell.env("HOME") + "/.cache/quickshell/spotlight_emoji_usage.json"

    readonly property string dataDir:   Quickshell.shellDir + "/assets/emoji-data/"

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var emojiDb: []   // [{ symbol, desc }], by description
    property var usage:   ({})
    property bool _usageBroken: false   // unreadable file: counts stay in memory, the file is left alone

    // ── LOADER ────────────────────────────────────────────────────────────────
    FileView { id: emojiFile; path: root.dataDir + "emoji.csv"; onLoaded: root._parse() }
    FileView { id: mathFile;  path: root.dataDir + "math.csv";  onLoaded: root._parse() }
    FileView {
        id: usageView
        path:        root.usageFile
        printErrors: false
        onLoaded: {
            try   { root.usage = JSON.parse(text()) || {}; root._usageBroken = false }
            catch (e) { root._usageBroken = text().trim() !== "" }
        }
    }

    function _parse() {
        if (!emojiFile.loaded || !mathFile.loaded) return
        const db = []
        for (const line of (emojiFile.text() + "\n" + mathFile.text()).split("\n")) {
            const m = line.trim().match(/^(\S+)\s*(.*)$/)
            if (m) db.push({ symbol: m[1], desc: (m[2] || m[1]).replace(/<[^>]+>/g, "").replace(/\s+/g, " ").trim() })
        }
        // Lower-cased once per entry: the sort compares each many times
        const keyed = db.map(e => [e.desc.toLowerCase(), e])
        keyed.sort((a, b) => a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0)
        root.emojiDb = keyed.map(k => k[1])
    }

    // ── SEARCH ────────────────────────────────────────────────────────────────
    // Matches each search term against word-start in the description OR the symbol itself.
    function search(query, limit) {
        const terms = query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0)
        
        const matched = root.emojiDb.filter(item => {
            if (terms.length === 0) return true
            const words  = item.desc.toLowerCase().split(/\s+/)
            const symLow = item.symbol.toLowerCase()
            return terms.every(t => words.some(w => w.startsWith(t)) || symLow.includes(t))
        })

        let used = matched.filter(e => root.usage[e.symbol] > 0).sort((a, b) => root.usage[b.symbol] - root.usage[a.symbol])
        used = used.slice(0, 10)

        const rest = matched.filter(e => !used.includes(e))

        let results = []
        const mapEmoji = (item) => ({ name: item.desc, iconText: item.symbol, action: item.symbol, type: "emoji" })

        if (used.length > 0) {
            results = results.concat(used.map(mapEmoji))
            if (rest.length > 0) {
                results.push({ name: "---", iconText: "", action: "", type: "divider" })
            }
        }

        if (rest.length > 0) {
            results = results.concat(rest.slice(0, limit).map(mapEmoji))
        }

        return results.slice(0, limit)
    }

    // ── USAGE TRACKING ────────────────────────────────────────────────────────
    function trackUsage(symbol) {
        const u = Object.assign({}, root.usage)
        u[symbol] = (u[symbol] || 0) + 1
        root.usage = u
        if (!root._usageBroken) usageView.setText(JSON.stringify(u))
    }
}
