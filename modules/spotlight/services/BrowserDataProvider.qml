import QtQuick
import Quickshell
import Quickshell.Io

// BrowserDataProvider — Vivaldi bookmarks (JSON) and history for the web engine.
// History is queried on a throwaway copy in $XDG_RUNTIME_DIR (deleted right after),
// so Vivaldi's own database is never locked or modified. Nothing is read at
// startup: WebSearchEngine calls refresh() each time Spotlight opens.

Item {
    id: root

    readonly property string vivaldiDir:    Quickshell.env("HOME") + "/.config/vivaldi/Default"
    readonly property string bookmarksPath: vivaldiDir + "/Bookmarks"
    readonly property string historyPath:   vivaldiDir + "/History"
    readonly property string runtimeDir:    Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string tmpHistoryDb:  runtimeDir + "/qs_vivaldi_history.db"

    property var bookmarksList: []
    property var historyList:   []

    // Runs read-only on the copy, then removes it
    readonly property string historyCmd:
        "if [ -f '" + root.historyPath + "' ]; then " +
        "cp -f '" + root.historyPath + "' '" + root.tmpHistoryDb + "' 2>/dev/null && " +
        "sqlite3 -readonly -separator '\t' '" + root.tmpHistoryDb + "' " +
        "\"SELECT title, url, visit_count, typed_count FROM urls " +
        "WHERE hidden = 0 AND url NOT LIKE 'chrome-extension://%' AND url NOT LIKE 'vivaldi://%' AND url NOT LIKE 'file://%' " +
        "ORDER BY typed_count DESC, visit_count DESC, last_visit_time DESC LIMIT 600;\" 2>/dev/null; " +
        "rm -f '" + root.tmpHistoryDb + "'; " +
        "fi"

    function refresh() {
        bookmarksFile.reload()
        if (!historyProc.running) historyProc.running = true
    }

    function cleanDisplayUrl(rawUrl) {
        return String(rawUrl || "")
            .replace(/^https?:\/\/(www\.)?/i, "")
            .replace(/\/$/, "")
    }

    function _walkBookmarks(node, out, seen) {
        if (!node) return
        if (node.type === "url" && node.url) {
            const u = String(node.url)
            if (!u.startsWith("chrome://") && !u.startsWith("vivaldi://") && !seen[u]) {
                seen[u] = true
                const shortUrl = root.cleanDisplayUrl(u)
                const title = String(node.name || shortUrl).trim()
                out.push({
                    title:      title,
                    url:        u,
                    shortUrl:   shortUrl,
                    searchText: (title + " " + shortUrl).toLowerCase(),
                    source:     "Bookmark",
                    iconText:   "󰃀",
                    score:      500
                })
            }
        }
        if (node.children && Array.isArray(node.children)) {
            for (let i = 0; i < node.children.length; i++) {
                _walkBookmarks(node.children[i], out, seen)
            }
        }
    }

    FileView {
        id: bookmarksFile
        path: root.bookmarksPath
        watchChanges: false
        preload: false
        onTextChanged: {
            try {
                const data = JSON.parse(text())
                const out = []
                const seen = {}
                if (data && data.roots) {
                    root._walkBookmarks(data.roots.bookmark_bar, out, seen)
                    root._walkBookmarks(data.roots.other, out, seen)
                    root._walkBookmarks(data.roots.synced, out, seen)
                }
                root.bookmarksList = out
            } catch (e) {
                // Ignore transient parse errors if browser is mid-write
            }
        }
    }

    Process {
        id: historyProc
        command: ["bash", "-c", root.historyCmd]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text).trim().split("\n")
                const out = []
                const seen = {}

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    const parts = line.split("\t")
                    if (parts.length < 2) continue

                    const rawTitle = parts[0].trim()
                    const url      = parts[1].trim()
                    const visits   = parseInt(parts[2] || "1", 10) || 1
                    const typed    = parseInt(parts[3] || "0", 10) || 0

                    if (!url || seen[url]) continue
                    seen[url] = true

                    const shortUrl = root.cleanDisplayUrl(url)
                    if ( seen[shortUrl] ) continue
                    seen[shortUrl] = true

                    const title = rawTitle !== "" ? rawTitle : shortUrl
                    out.push({
                        title:      title,
                        url:        url,
                        shortUrl:   shortUrl,
                        searchText: (title + " " + shortUrl).toLowerCase(),
                        source:     "History",
                        iconText:   "󰋚",
                        score:      Math.min(400, visits * 5 + typed * 25)
                    })
                }
                root.historyList = out
            }
        }
    }

    function queryLocal(query, maxItems) {
        const q = query.trim().toLowerCase()
        if (q === "") return []

        const matches = []
        const seenUrls = {}

        function evaluateEntry(item) {
            const key = item.shortUrl.toLowerCase()
            if (seenUrls[key]) return

            const idxUrl   = key.indexOf(q)
            const idxTitle = item.title.toLowerCase().indexOf(q)
            if (idxUrl === -1 && idxTitle === -1) return

            seenUrls[key] = true

            let rank = item.score
            // Strong boost if domain/URL starts directly with query (e.g. "y" -> "youtube.com")
            if (idxUrl === 0) rank += 2000
            else if (key.includes("/" + q) || key.includes("." + q)) rank += 800
            if (idxTitle === 0) rank += 1000
            else if (idxTitle > 0) rank += 300

            matches.push({
                name:     item.title + "  —  " + item.shortUrl,
                iconText: item.iconText,
                action:   "xdg-open '" + item.url.replace(/'/g, "'\\''") + "'",
                type:     "web",
                desc:     item.source,
                rank:     rank
            })
        }

        for (let i = 0; i < root.bookmarksList.length; i++) evaluateEntry(root.bookmarksList[i])
        for (let i = 0; i < root.historyList.length; i++)   evaluateEntry(root.historyList[i])

        matches.sort((a, b) => b.rank - a.rank)
        return matches.slice(0, maxItems)
    }
}
