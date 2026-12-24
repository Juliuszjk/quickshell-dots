import QtQuick
import Quickshell.Io

// WebSuggestProvider — live search autocomplete suggestions from Google's JSON endpoint.
Item {
    id: root

    property string pendingQuery: ""
    property string activeQuery:  ""

    signal suggestionsReady(string query, var suggestions)

    Timer {
        id: debounceTimer
        interval: 120
        repeat: false
        onTriggered: root._startFetch(root.pendingQuery)
    }

    Process {
        id: fetchProc
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(String(text).trim())
                    if (Array.isArray(parsed) && Array.isArray(parsed[1])) {
                        const list = parsed[1]
                            .map(s => String(s).trim())
                            .filter(s => s.length > 0 && s.toLowerCase() !== root.activeQuery.toLowerCase())
                            .slice(0, 5)
                        root.suggestionsReady(root.activeQuery, list)
                    }
                } catch (e) {
                    root.suggestionsReady(root.activeQuery, [])
                }
            }
        }
    }

    function request(query) {
        const q = query.trim()
        if (q === "") {
            debounceTimer.stop()
            fetchProc.running = false
            return
        }
        root.pendingQuery = q
        debounceTimer.restart()
    }

    function cancel() {
        debounceTimer.stop()
        fetchProc.running = false
        root.pendingQuery = ""
    }

    function _startFetch(q) {
        root.activeQuery = q
        const url = "https://suggestqueries.google.com/complete/search?client=firefox&q=" + encodeURIComponent(q)
        fetchProc.running = false
        fetchProc.command = ["curl", "-s", "-m", "2", "-A", "Mozilla/5.0", url]
        fetchProc.running = true
    }
}
