import QtQuick
import Quickshell
import Quickshell.Io

// BrowserDataProvider — Zen bookmarks and history for the web engine.
// Both live in places.sqlite, queried on a throwaway copy in $XDG_RUNTIME_DIR
// (deleted right after), so Zen's own database is never locked or modified.
// Nothing is read at startup: WebSearchEngine calls refresh() each time Spotlight opens.

Item {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────
    readonly property string zenDir:     Quickshell.env("HOME") + "/.config/zen"
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string tmpPlacesDb: runtimeDir + "/qs_zen_places.db"
    readonly property int    historyLimit: 600

    // ── STATE ─────────────────────────────────────────────────────────────
    property var bookmarksList: []
    property var historyList:   []

    // ── QUERIES ───────────────────────────────────────────────────────────
    // Titles may hold tabs/newlines, which would break the line-based output
    function _sqlClean(expr) {
        return "replace(replace(" + expr + ", char(9), ' '), char(10), ' ')"
    }

    readonly property string placesSql:
        "SELECT 'Bookmark', " + _sqlClean("COALESCE(b.title, p.title, '')") + ", p.url, p.visit_count, p.typed " +
        "FROM moz_bookmarks b JOIN moz_places p ON p.id = b.fk " +
        "WHERE b.type = 1 AND p.url LIKE 'http%' " +
        "UNION ALL SELECT * FROM (" +
        "SELECT 'History', " + _sqlClean("COALESCE(title, '')") + ", url, visit_count, typed " +
        "FROM moz_places WHERE hidden = 0 AND visit_count > 0 AND url LIKE 'http%' " +
        "ORDER BY frecency DESC LIMIT " + historyLimit + ");"

    // $1 zen dir, $2 temp db, $3 sql. The profile comes from installs.ini because
    // profiles.ini marks a different, unused one as default. The -wal copy is required:
    // Zen keeps recent visits there until a checkpoint.
    readonly property string placesScript:
        'profile=$(sed -n "s/^Default=//p" "$1/installs.ini" | head -1); ' +
        'places="$1/$profile/places.sqlite"; ' +
        '[ -f "$places" ] || exit 0; ' +
        'trap \'rm -f "$2" "$2-wal" "$2-shm"\' EXIT; ' +
        'cp -f "$places" "$2" || exit 0; ' +
        'cp -f "$places-wal" "$2-wal" 2>/dev/null; ' +
        'sqlite3 -separator "$(printf "\\t")" "$2" "$3" 2>/dev/null'

    // ── HELPERS ───────────────────────────────────────────────────────────
    function refresh() {
        if (!placesProc.running) placesProc.running = true
    }

    function cleanDisplayUrl(rawUrl) {
        return String(rawUrl || "")
            .replace(/^https?:\/\/(www\.)?/i, "")
            .replace(/\/$/, "")
    }

    function _makeEntry(source, rawTitle, url, visits, typed) {
        const shortUrl = root.cleanDisplayUrl(url)
        const title = rawTitle !== "" ? rawTitle : shortUrl
        const isBookmark = source === "Bookmark"
        return {
            title:      title,
            url:        url,
            shortUrl:   shortUrl,
            searchText: (title + " " + shortUrl).toLowerCase(),
            source:     source,
            iconText:   isBookmark ? "󰃀" : "󰋚",
            score:      isBookmark ? 500 : Math.min(400, visits * 5 + typed * 25)
        }
    }

    // ── DATA ──────────────────────────────────────────────────────────────
    Process {
        id: placesProc
        command: ["bash", "-c", root.placesScript, "bash", root.zenDir, root.tmpPlacesDb, root.placesSql]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text).trim().split("\n")
                const bookmarks = []
                const history = []
                const seen = {}

                for (let i = 0; i < lines.length; i++) {
                    const parts = lines[i].split("\t")
                    if (parts.length < 3) continue

                    const source = parts[0]
                    const url    = parts[2].trim()
                    if (!url) continue

                    const entry = root._makeEntry(source, parts[1].trim(),
                        url, parseInt(parts[3] || "0", 10) || 0, parseInt(parts[4] || "0", 10) || 0)

                    const key = source + " " + entry.shortUrl
                    if (seen[key]) continue
                    seen[key] = true

                    if (source === "Bookmark") bookmarks.push(entry)
                    else history.push(entry)
                }

                // A copy taken mid-checkpoint can fail to open: keep the last good lists
                if (bookmarks.length === 0 && history.length === 0) return
                root.bookmarksList = bookmarks
                root.historyList = history
            }
        }
    }

    // ── QUERY ─────────────────────────────────────────────────────────────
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
