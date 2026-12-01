pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// UsosService — the USOS timetable (classes), a layer separate from Google Calendar.
// scripts/usos-plan downloads the USOSweb shared plan (`usosPlanUrl` in
// private.json) into $XDG_CACHE_HOME/quickshell/usos-plan.json and keeps the last
// good plan through USOS maintenance breaks; this service only reads that cache, so
// the plan shows offline. Fetched at startup, retried with a backoff until it
// succeeds while there is no plan younger than maxAge; after that only when a view
// opens and the plan is older than maxAge (ensureFresh()); no polling timer.

Singleton {
    id: root

    readonly property int    maxAge:     3 * 3600000
    readonly property int    staleAge:   24 * 3600000
    readonly property int    retryDelay: 300000          // after a failed fetch
    // Between first-sync attempts; the last value repeats until one succeeds
    readonly property var    retryDelays: [5000, 15000, 30000, 60000, 120000]
    readonly property string script:     Quickshell.shellDir + "/scripts/usos-plan"
    readonly property string cachePath:  (Quickshell.env("XDG_CACHE_HOME")
                                          || Quickshell.env("HOME") + "/.cache")
                                         + "/quickshell/usos-plan.json"

    property var    classes:  []
    readonly property bool configured: Private.usosPlanUrl !== ""
    property bool   ready:    false
    property bool   loading:  false
    property var    lastSync: null
    property string errorMsg: ""
    readonly property bool stale: root.fetchFailed
        || (root.lastSync !== null && root.checkedAt - root.lastSync.getTime() > root.staleAge)

    property bool   fetchFailed: false
    property real   lastAttempt: 0
    // Time `stale` was last evaluated against; moved by refresh()/ensureFresh(), as
    // there is no timer
    property real   checkedAt:   Date.now()

    function classesForDate(dateStr) {
        return root.classes.filter(c => c.startDate === dateStr)
    }

    function classAt(ms) {
        return root.classes.find(c => c.start <= ms && ms < c.end) || null
    }

    function nextClasses(ms, n) {
        return root.classes.filter(c => c.start > ms).slice(0, n)
    }

    function refresh() {
        root.checkedAt = Date.now()
        if (!root.configured || fetchProc.running) return
        root.loading     = true
        root.lastAttempt = Date.now()
        fetchProc.err    = ""
        fetchProc.code   = -1
        fetchProc.running = true
    }

    // Called by the views when they open: refetches only an old plan, and waits
    // retryDelay after a failure so a USOS break isn't hammered
    function ensureFresh() {
        root.checkedAt = Date.now()
        if (!root.configured) return
        if (root.fetchFailed && Date.now() - root.lastAttempt < root.retryDelay) return
        if (root.planOld()) root.refresh()
    }

    FileView {
        id: cacheFile
        path: root.cachePath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(cacheFile.text())
                root.classes  = Array.isArray(data.classes) ? data.classes : []
                root.lastSync = data.fetched ? new Date(data.fetched) : null
                root.ready    = true
            } catch (e) {
                root.errorMsg = "Unreadable timetable cache"
            }
        }
    }

    Process {
        id: fetchProc
        command: [root.script]
        property string err:  ""
        property int    code: -1                         // -1 while running
        stderr: StdioCollector {
            onStreamFinished: {
                fetchProc.err = String(text || "").trim()
                // stderr can close after onExited; fill the message in then
                if (fetchProc.code > 0) fetchProc.showError()
            }
        }
        function showError() {
            const msg = fetchProc.err.split("\n").pop().replace(/^usos-plan:\s*/, "")
            root.errorMsg = msg || "Timetable update failed (exit " + fetchProc.code + ")"
        }
        onExited: function(code) {
            fetchProc.code   = code
            root.fetchFailed = code !== 0
            root.checkedAt   = Date.now()
            if (code === 0) {
                root.errorMsg = ""
                firstSync.stop()
                firstSync.done = true
                cacheFile.reload()   // the script replaces the file by rename
            } else {
                fetchProc.showError()
                if (!firstSync.done && root.planOld()) {
                    firstSync.interval = root.retryDelays[Math.min(firstSync.attempt++,
                                                                   root.retryDelays.length - 1)]
                    firstSync.restart()
                }
            }
            root.loading     = false
        }
    }

    // Until the first fetch of this session succeeds (no network yet after boot),
    // unless a plan younger than maxAge is already cached
    Timer {
        id: firstSync
        property int  attempt: 0
        property bool done:    false
        onTriggered: if (root.planOld()) root.refresh()
    }

    function planOld() {
        return !root.lastSync || Date.now() - root.lastSync.getTime() > root.maxAge
    }

    // Fetches once Private has loaded the URL, and again when the URL is changed
    Connections {
        target: Private
        function onUsosPlanUrlChanged() { root.refresh() }
    }

    Component.onCompleted: refresh()
}
