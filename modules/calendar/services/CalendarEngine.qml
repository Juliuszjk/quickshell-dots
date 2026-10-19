import QtQuick
import Quickshell.Io
import "../../../services"
import "../../../utils"

// CalendarEngine — reads events from gcalcli (Google Calendar).
// Auto-refreshes every 5 minutes.

Item {
    id: root

    readonly property int    refreshInterval: 300000
    readonly property int    loadDays:        365
    readonly property string gcalcliBin:      "gcalcli"

    property var    events:      []
    property bool   loading:     false
    property var    lastRefresh: null
    property string errorMsg:    ""
    property bool   ready:       false

    signal eventsLoaded()

    function shellQuote(s) {
        return "'" + String(s || "").replace(/'/g, "'\\''") + "'"
    }

    function eventsForDate(dateStr) {
        return root.events.filter(function(e) { return e.startDate === dateStr })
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
        return d.toLocaleDateString("en-GB", { weekday: "short", day: "numeric", month: "short" })
    }

    function uniqueCalendars() {
        const seen = {}, out = []
        for (const e of root.events)
            if (e.calendar && !seen[e.calendar]) { seen[e.calendar] = true; out.push(e.calendar) }
        return out
    }

    Process {
        id:      procFetch
        running: false
        command: ["gcalcli", "agenda", "today", root.loadDays + "d",
                  "--details", "all", "--tsv"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false
                const lines  = String(text || "").trim().split("\n")
                const result = []
                for (const line of lines) {
                    if (!line.trim()) continue
                    const c = line.split("\t")
                    if (c.length < 10) continue
                    const id    = (c[0]  || "").trim()
                    const sDate = (c[1]  || "").trim()
                    const sTime = (c[2]  || "").trim()
                    const eDate = (c[3]  || "").trim()
                    const eTime = (c[4]  || "").trim()
                    const title = (c[9]  || "").trim()
                    const loc   = (c[10] || "").trim()
                    const desc  = (c[11] || "").trim()
                    const cal   = (c[12] || "").trim()
                    if (id === "id" || !title || !sDate) continue
                    result.push({
                        id: id, title: title,
                        startDate: sDate, startTime: sTime,
                        endDate:   eDate, endTime:   eTime,
                        allDay:    sTime === "" || sTime === "00:00",
                        location: loc, description: desc, calendar: cal
                    })
                }
                root.events      = result
                root.ready       = true
                root.lastRefresh = new Date()
                root.errorMsg    = ""
                root.eventsLoaded()
            }
        }
        onExited: function(code) {
            root.loading = false
            if (code !== 0)
                root.errorMsg = "gcalcli failed (exit " + code + ")"
        }
    }

    Process {
        id:      procCreate
        running: false
        property string outStr: ""
        command: ["bash", "-c", "true"]
        stdout: StdioCollector {
            onStreamFinished: procCreate.outStr = text
        }
        onExited: function(code) {
            if (code === 0) {
                root.errorMsg = ""
                Qt.callLater(root.refresh)
            } else {
                const raw   = String(procCreate.outStr || "").trim()
                const clean = raw.replace(/\x1b\[[0-9;]*m/g, "").replace(/\n/g, " ")
                root.errorMsg = clean !== "" ? ("Error: " + clean).substring(0, 80)
                                             : "Failed to create (exit " + code + ")"
            }
            procCreate.outStr = ""
        }
    }

    Process {
        id:      procDelete
        running: false
        command: ["bash", "-c", "true"]
        onExited: function(code) {
            if (code === 0) { root.errorMsg = ""; Qt.callLater(root.refresh) }
            else root.errorMsg = "Failed to delete event"
        }
    }

    Process {
        id:      procHardRefresh
        running: false
        command: ["gcalcli", "--refresh", "list"]
        onExited: function(code) {
            if (code === 0) {
                root.errorMsg = ""
                Qt.callLater(root.refresh)
            } else {
                root.errorMsg = "Hard refresh failed (exit " + code + ")"
                root.loading  = false
            }
        }
    }

    Timer {
        interval: root.refreshInterval; repeat: true; running: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    readonly property string defaultCalendar: Private.calendarEmail

    function refresh() {
        if (procFetch.running || procHardRefresh.running) return
        root.loading  = true
        root.errorMsg = ""
        procFetch.running = true
    }

    function hardRefresh() {
        if (procFetch.running || procHardRefresh.running) return
        root.loading  = true
        root.errorMsg = ""
        procHardRefresh.running = true
    }

    function createEvent(title, startDt, endDt, allDay, location, description, calendar) {
        if (!title || !title.trim()) return
        const cal = (calendar && calendar.trim()) ? calendar.trim() : root.defaultCalendar
        let cmd = root.gcalcliBin
             + " --calendar " + root.shellQuote(cal)
             + " add --noprompt"
             + " --title "    + root.shellQuote(title.trim())
             + " --when "     + root.shellQuote(startDt)
        // All-day events from the editor are single-day; timed events end at endDt
        if (allDay) cmd += " --allday --duration 1"
        else        cmd += " --end " + root.shellQuote(endDt)
        if (location)    cmd += " --where "       + root.shellQuote(location)
        if (description) cmd += " --description " + root.shellQuote(description)
        procCreate.command = ["bash", "-c", cmd + " 2>&1"]
        procCreate.running = true
    }

    // gcalcli can only delete by text search, so the search is narrowed to the
    // event's calendar and its own date range to avoid hitting other events.
    function deleteEvent(evt) {
        if (!evt || !evt.title) return
        const endDay = Dates.moveDate(evt.endDate || evt.startDate, 1).dateStr
        let cmd = root.gcalcliBin
        if (evt.calendar) cmd += " --calendar " + root.shellQuote(evt.calendar)
        cmd += " delete --iamaexpert " + root.shellQuote(evt.title)
             + " " + root.shellQuote(evt.startDate) + " " + root.shellQuote(endDay)
        procDelete.command = ["bash", "-c", cmd]
        procDelete.running = true
    }

    Component.onCompleted: refresh()
}
