pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CalendarService — the user's Google Calendar events through scripts/gcal (the
// Calendar API with gcalcli's sign-in), shared by the calendar menu, the Dashboard
// and the bar clock so the fetch runs once. The first sync after startup retries
// with a backoff until it succeeds; after that, data is refetched only when a view
// opens and it is older than maxAge (ensureFresh()); no polling timer. The last
// good fetch is kept in $XDG_CACHE_HOME/quickshell/gcal.json and shown at startup
// until a fetch finishes. Writes (create, update, delete) run one at a time from
// a queue, followed by one refetch.

Singleton {
    id: root

    readonly property int    maxAge:      300000
    // Between first-sync attempts; the last value repeats until one succeeds
    readonly property var    retryDelays: [5000, 15000, 30000, 60000, 120000]
    readonly property string script:      Quickshell.shellDir + "/scripts/gcal"

    // Events as scripts/gcal prints them (see its header); an all-day event's
    // endDate is the last day it covers
    property var    events:      []
    property var    calendars:   []
    property bool   loading:     false
    property var    lastRefresh: null
    property bool   ready:       false
    // The last fetch failed and the events shown come from the disk cache
    property bool   stale:       false
    // A failed write outlives the refetch that follows it; a failed fetch doesn't
    property string fetchError:  ""
    property string actionError: ""
    readonly property string errorMsg: actionError !== "" ? actionError : fetchError

    // [{ id, name }] the user may write to (owner or writer access), primary first
    readonly property var writableCalendars: root.calendars
        .filter(c => c.writable).sort((a, b) => b.primary - a.primary)
        .map(c => ({ id: c.id, name: c.name }))
    readonly property string defaultCalendar: {
        const p = root.calendars.find(c => c.primary)
        return p ? p.id : Private.calendarEmail
    }

    // Every event covering the day, a multi-day one on each of its days
    function eventsForDate(dateStr) {
        const p    = dateStr.split("-")
        const from = new Date(+p[0], +p[1] - 1, +p[2]).getTime()
        const to   = new Date(+p[0], +p[1] - 1, +p[2] + 1).getTime()
        return root.events.filter(e => e.start < to && (e.end > from || e.start >= from))
    }

    function searchEvents(query) {
        if (!query) return []
        const q = query.toLowerCase()
        return root.events.filter(function(e) {
            return (e.title && e.title.toLowerCase().includes(q))
                || (e.description && e.description.toLowerCase().includes(q))
                || (e.location && e.location.toLowerCase().includes(q))
        })
    }

    function formatDateLabel(dateStr) {
        if (!dateStr) return ""
        const d        = new Date(dateStr + "T12:00:00")
        const today    = new Date(); today.setHours(0, 0, 0, 0)
        const tomorrow = new Date(today); tomorrow.setDate(today.getDate() + 1)
        const target   = new Date(d); target.setHours(0, 0, 0, 0)
        if (target.getTime() === today.getTime())    return "Today"
        if (target.getTime() === tomorrow.getTime()) return "Tomorrow"
        return Qt.locale("en_GB").toString(d, "ddd d MMM")
    }

    // Applies scripts/gcal's list output; false when it isn't one
    function apply(text) {
        try {
            const data = JSON.parse(text)
            if (!Array.isArray(data.events) || !Array.isArray(data.calendars)) return false
            root.events    = data.events
            root.calendars = data.calendars
            root.ready     = true
            return true
        } catch (e) {
            return false
        }
    }

    // The script's one-line reason from its stderr
    function _reason(err) {
        const lines = String(err || "").split("\n").filter(l => l.trim() !== "")
        return lines.length ? lines[lines.length - 1].replace(/^gcal:\s*/, "") : ""
    }

    // ── DISK CACHE ────────────────────────────────────────────────────────────
    // Last good fetch, so events show after a restart without network. Read once
    // at startup; ignored when a fetch has already finished.
    FileView {
        id:   cache
        path: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache")
              + "/quickshell/gcal.json"
        atomicWrites: true
        onLoaded: if (!root.lastRefresh) root.apply(cache.text())
    }

    // ── FETCH ─────────────────────────────────────────────────────────────────
    // The streams can close before or after the process exits; the result is
    // applied once all three are known, and only a good fetch replaces the
    // events and the cache
    Process {
        id:      procFetch
        command: [root.script, "list"]
        property string out:      ""
        property string err:      ""
        property int    closed:   0
        property int    exitCode: -1
        function finish() {
            if (closed < 2 || exitCode < 0) return
            root.loading = false
            if (exitCode === 0 && root.apply(out)) {
                root.lastRefresh = new Date()
                root.fetchError  = ""
                root.stale       = false
                firstSync.stop()
                cache.setText(out)
            } else {
                root.fetchError = root._reason(err) || "Sync failed (exit " + exitCode + ")"
                root.stale      = root.ready
                if (!root.lastRefresh) {
                    firstSync.interval = root.retryDelays[Math.min(firstSync.attempt++,
                                                                   root.retryDelays.length - 1)]
                    firstSync.restart()
                }
            }
            if (root._refetch) { root._refetch = false; Qt.callLater(root._fetch) }
        }
        stdout: StdioCollector {
            onStreamFinished: { procFetch.out = String(text || ""); procFetch.closed++; procFetch.finish() }
        }
        stderr: StdioCollector {
            onStreamFinished: { procFetch.err = String(text || ""); procFetch.closed++; procFetch.finish() }
        }
        onExited: function(code) {
            procFetch.exitCode = code
            procFetch.finish()
        }
    }

    // Until the first fetch of this session succeeds (no network yet after boot)
    Timer {
        id: firstSync
        property int attempt: 0
        onTriggered: root._fetch()
    }

    // A write finished while a fetch ran, so its result may predate the write:
    // fetch again once it ends
    property bool _refetch: false

    function _fetch(again) {
        if (root.loading) { if (again) root._refetch = true; return }
        root.loading       = true
        procFetch.out      = ""
        procFetch.err      = ""
        procFetch.closed   = 0
        procFetch.exitCode = -1
        procFetch.running  = true
    }

    function refresh() {
        root.actionError = ""
        root._fetch()
    }

    // Called by the views when they open: refetches only stale data
    function ensureFresh() {
        if (!root.lastRefresh || Date.now() - root.lastRefresh.getTime() > root.maxAge)
            root.refresh()
    }

    // The script reads the calendar list on every fetch: no cache left to drop
    function hardRefresh() { root.refresh() }

    // ── WRITES ────────────────────────────────────────────────────────────────
    // One at a time, in order (an edit right after a create must see it); one
    // refetch once the queue is empty, if anything succeeded
    property var  _queue:   []
    property bool _busy:    false
    property bool _changed: false

    Process {
        id: procAction
        property string err:      ""
        property bool   errDone:  false
        property int    exitCode: -1
        function finish() {
            if (!errDone || exitCode < 0) return
            if (exitCode === 0) root._changed = true
            else root.actionError = (root._reason(err)
                                     || "Calendar change failed (exit " + exitCode + ")").substring(0, 80)
            root._busy = false
            Qt.callLater(root._next)
        }
        stderr: StdioCollector {
            onStreamFinished: { procAction.err = String(text || ""); procAction.errDone = true; procAction.finish() }
        }
        onExited: function(code) {
            procAction.exitCode = code
            procAction.finish()
        }
    }

    function _enqueue(args) {
        root.actionError = ""
        root._queue = root._queue.concat([args])
        root._next()
    }

    function _next() {
        if (root._busy) return
        if (root._queue.length === 0) {
            if (root._changed) { root._changed = false; root._fetch(true) }
            return
        }
        root._busy          = true
        procAction.command  = [root.script].concat(root._queue[0])
        root._queue         = root._queue.slice(1)
        procAction.err      = ""
        procAction.errDone  = false
        procAction.exitCode = -1
        procAction.running  = true
    }

    // startDt/endDt: "yyyy-MM-dd HH:mm", or "yyyy-MM-dd" for an all-day event
    // (endDt then the last day it covers); calendar: an id, default the primary
    function createEvent(title, startDt, endDt, allDay, location, description, calendar) {
        if (!title || !title.trim()) return
        root._enqueue(["create", JSON.stringify({
            title: title.trim(), allDay: allDay, start: startDt, end: endDt,
            location: location || "", description: description || "",
            calendarId: calendar || root.defaultCalendar
        })])
    }

    // Patches only what differs from evt, so what the editor doesn't show
    // (reminders, colour, guests) and the event's id stay. The editor has one date:
    // an unchanged time keeps a multi-day span, a moved all-day event its length.
    function updateEvent(evt, title, startDt, endDt, allDay, location, description, calendar) {
        if (!evt || !evt.id || !title || !title.trim()) return
        if (evt.writable === false) { root.actionError = "This calendar is read-only"; return }
        const f = {}
        if (title.trim() !== evt.title)                       f.title       = title.trim()
        if ((location || "") !== (evt.location || ""))       f.location    = location || ""
        if ((description || "") !== (evt.description || "")) f.description = description || ""
        if (calendar && calendar !== evt.calendarId)          f.calendarId  = calendar
        const sameTime = allDay === evt.allDay && startDt.substring(0, 10) === evt.startDate
            && (allDay || (startDt.substring(11) === evt.startTime && endDt.substring(11) === evt.endTime))
        if (!sameTime) {
            f.allDay = allDay
            f.start  = startDt
            f.end    = endDt
            // The editor has one date, so an event spanning days keeps its span
            if (allDay === evt.allDay && evt.endDate > evt.startDate) {
                const span = Math.round((new Date(evt.endDate + "T12:00:00")
                                       - new Date(evt.startDate + "T12:00:00")) / 86400000)
                const end = new Date(startDt.substring(0, 10) + "T12:00:00")
                end.setDate(end.getDate() + span)
                f.end = Qt.formatDate(end, "yyyy-MM-dd") + (allDay ? "" : endDt.substring(10))
            }
        }
        if (Object.keys(f).length === 0) return
        root._enqueue(["update", evt.calendarId, evt.id, JSON.stringify(f)])
    }

    // Deletes exactly this event, by its calendar and id
    function deleteEvent(evt) {
        if (!evt || !evt.id || !evt.calendarId) return
        if (evt.writable === false) { root.actionError = "This calendar is read-only"; return }
        root._enqueue(["delete", evt.calendarId, evt.id])
    }

    Component.onCompleted: _fetch()
}
