import QtQuick

// WebSearchEngine — coordinates local browser data (Bookmarks + History) and live
// Google Suggestions into a unified Omnibox result list.
Item {
    id: root

    readonly property string searchUrl:   "https://www.google.com/search?q="
    readonly property string searchLabel: "Search Google: "
    readonly property string openLabel:   "Open URL: "

    property string lastQuery:       ""
    property var    liveSuggestions: []

    signal resultsUpdated(var items)

    BrowserDataProvider {
        id: browserData
    }

    WebSuggestProvider {
        id: suggestProvider
        onSuggestionsReady: (q, list) => {
            if (q !== root.lastQuery) return
            root.liveSuggestions = list
            root.resultsUpdated(root.buildResults(q, true))
        }
    }

    function refresh() {
        browserData.refresh()
        root.liveSuggestions = []
        root.lastQuery = ""
    }

    function isUrl(str) {
        const urlPattern = /^(https?:\/\/)?([\w\-]+\.)+[a-z]{2,}(:\d+)?(\/.*)?$/i
        return urlPattern.test(str)
    }

    function makeSearchItem(query) {
        const q = query.trim()
        const isLink = root.isUrl(q)
        const targetUrl = isLink
            ? (q.startsWith("http") ? q : "https://" + q)
            : root.searchUrl + encodeURIComponent(q)
        const displayName = isLink
            ? root.openLabel + "'" + q + "'"
            : root.searchLabel + "'" + q + "'"

        return {
            name:     displayName,
            iconText: isLink ? "󰖟" : "󰍉",
            action:   "xdg-open '" + targetUrl.replace(/'/g, "'\\''") + "'",
            type:     "web",
            desc:     isLink ? "Direct URL" : "Google Search"
        }
    }

    function search(query, isDedicatedWebMode) {
        const q = query.trim()
        if (q === "") {
            suggestProvider.cancel()
            return []
        }

        // In global Spotlight mode (without "?"), return just the single fallback item
        if (!isDedicatedWebMode) {
            return [makeSearchItem(q)]
        }

        if (q !== root.lastQuery) {
            root.lastQuery = q
            root.liveSuggestions = []
            suggestProvider.request(q)
        }

        return buildResults(q, true)
    }

    function buildResults(q, isDedicatedWebMode) {
        if (!isDedicatedWebMode) return [makeSearchItem(q)]

        const out = []
        const localMatches = browserData.queryLocal(q, 6)
        const primarySearch = makeSearchItem(q)

        // 1. Top domain/history match first (Omnibox style) if it has a high match score
        let startIdx = 0
        if (localMatches.length > 0 && localMatches[0].rank >= 1000) {
            out.push(localMatches[0])
            startIdx = 1
        }

        // 2. Direct Google Search / URL action
        out.push(primarySearch)

        // 3. Remaining History & Bookmark matches
        for (let i = startIdx; i < localMatches.length; i++) {
            out.push(localMatches[i])
        }

        // 4. Live Google Autocomplete suggestions
        for (let i = 0; i < root.liveSuggestions.length; i++) {
            const phrase = root.liveSuggestions[i]
            const targetUrl = root.searchUrl + encodeURIComponent(phrase)
            out.push({
                name:     phrase,
                iconText: "󰍉",
                action:   "xdg-open '" + targetUrl.replace(/'/g, "'\\''") + "'",
                type:     "web",
                desc:     "Google Suggest"
            })
        }

        return out
    }
}
