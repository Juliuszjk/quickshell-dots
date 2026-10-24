pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CalendarService — events from gcalcli (Google Calendar), shared by the calendar
// menu and the Dashboard calendar so gcalcli runs once. Fetched once at startup, then
// only when a view opens and the data is older than maxAge (ensureFresh()); no timer.

Singleton {
    id: root

    readonly property int    maxAge:          300000
    readonly property int    loadDays:        365
    readonly property string eventScript:     Quickshell.shellDir + "/utils/scripts/gcal-event.py"

    property var    events:      []
    property bool   loading:     false
    property var    lastRefresh: null
    property string errorMsg:    ""
    property bool   ready:       false

    // Calendars an event can be written to: account calendars (named by e-mail),
    // minus holiday ones
    readonly property var readOnlyPatterns: ["święt", "holiday", "holid", "uroczyst", "public"]
    readonly property var writableCalendars: {
        const cals = []
        for (const e of root.events) {
            if (!e.calendar || cals.includes(e.calendar)) continue
            const cal = e.calendar.toLowerCase()
            if (cal.includes("@") && !root.readOnlyPatterns.some(p => cal.includes(p))) cals.push(e.calendar)
        }
        return cals
    }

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
        return Qt.locale("en_GB").toString(d, "ddd d MMM")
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

    readonly property string defaultCalendar: Private.calendarEmail

    function refresh() {
        if (procFetch.running || procHardRefresh.running) return
        root.loading  = true
        root.errorMsg = ""
        procFetch.running = true
    }

    // Called by the views when they open: refetches only stale data
    function ensureFresh() {
        if (!root.lastRefresh || Date.now() - root.lastRefresh.getTime() > root.maxAge)
            root.refresh()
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
        let cmd = "gcalcli"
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

    // Deletes exactly this event by its id (gcalcli itself can only delete by text
    // search, which would also hit other events with the same title)
    function deleteEvent(evt) {
        if (!evt || !evt.id || !evt.calendar) return
        procDelete.command = [root.eventScript, "delete", evt.calendar, evt.id]
        procDelete.running = true
    }

    Component.onCompleted: refresh()
}
