import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../components"
import "../../../utils"

// CalendarMenu — the calendar window (Super+K; title `quickshell-calendar`,
// floated by a Hyprland window rule), movable by its header and fine to keep
// open. Week view (timetable) or Month view (grid + day timeline), cross-faded.
// The user's own Google events are the prominent layer, USOS classes a quiet
// one the Classes chip hides. A click on a block opens the detail panel; search
// lists matching own events. Keys: arrows move the day (±1) or week (±7), Enter
// opens the day's first item, Escape closes the panel, the search, the window.

Window {
    id: root

    width:   1500
    height:  1000
    title:   "quickshell-calendar"
    color:   "transparent"
    flags:   Qt.Window | Qt.FramelessWindowHint
    visible: false
    // Created by a Loader inside the shell root: Qt would defer showing it until an
    // implicit transient parent is shown, so the window never appeared
    transientParent: null

    // ── STATE ─────────────────────────────────────────────────────────────────
    property string view:         "week"   // "week" | "month"
    property bool   showClasses:  true
    property string selectedDate: Dates.todayStr()
    property string searchQuery:  ""
    property var    selectedItem: null     // shown in the detail panel
    property bool   editing:      false    // the panel holds the editor
    property var    editingEvent: null     // the own event being edited
    property string openDate:     ""       // day requested by openAt(), applied on show

    // ── SCALE ─────────────────────────────────────────────────────────────────
    // The layout is drawn for the default 980×640 and scaled up as the window grows
    // (half of the growth, so a maximised window isn't oversized); Ctrl+scroll and
    // Ctrl+−/+/0 add a zoom on top, persisted in the shell's state dir (the window
    // is unloaded on close).
    property alias zoom: zoomState.zoom
    readonly property real autoScale: Math.max(1, 1 + (Math.min(width / 980, height / 640) - 1) * 0.5)
    // Clamped here too: the saved value may be hand-edited
    readonly property real uiScale:   autoScale * Math.min(2.5, Math.max(0.6, zoom || 1))

    function zoomBy(factor) { root.zoom = Math.min(2.5, Math.max(0.6, root.zoom * factor)) }

    FileView {
        path:            Quickshell.statePath("calendar.json")
        printErrors:     false   // the file is missing until the first zoom
        blockLoading:    true    // the window is recreated on each open: no jump from 1×
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: zoomState
            property real zoom: 1.0
        }
    }

    Shortcut { sequences: [StandardKey.ZoomIn, "Ctrl+="]; onActivated: root.zoomBy(1.1) }
    Shortcut { sequences: [StandardKey.ZoomOut];          onActivated: root.zoomBy(1 / 1.1) }
    Shortcut { sequence:  "Ctrl+0";                       onActivated: root.zoom = 1.0 }

    readonly property bool   usosOn:      Svc.UsosService.configured
    readonly property string selectedKey: selectedItem ? selectedItem.key : ""

    // ── CLOCK ─────────────────────────────────────────────────────────────────
    // Now line, past blocks and "today": one tick per minute while shown
    property real nowMs: Date.now()
    readonly property string todayStr: {
        const d = new Date(root.nowMs)
        return Dates.cellDate(d.getFullYear(), d.getMonth(), d.getDate())
    }
    readonly property int nowMinutes: {
        const d = new Date(root.nowMs)
        return d.getHours() * 60 + d.getMinutes()
    }
    Timer {
        running:  root.visible
        repeat:   true
        interval: 60050 - root.nowMs % 60000
        onTriggered: root.nowMs = Date.now()
    }

    // ── ITEMS ─────────────────────────────────────────────────────────────────
    // One shape for both layers, so the views draw them alike:
    // { key, kind: "own" | "class", title, date, startTime, endTime, s, e (minutes),
    //   allDay, type, typeLabel, room, building, lecturer, group, location,
    //   calendar, description, evt (the CalendarService event) }
    // A multi-day event gets one item per day it covers, clipped to that day
    function _ownItem(e, dateStr) {
        const s = e.allDay || e.startDate < dateStr ? 0 : Dates.minutesOf(e.startTime)
        const end = e.allDay || e.endDate > dateStr ? 24 * 60 : Dates.minutesOf(e.endTime)
        return {
            key: "own:" + e.id + ":" + dateStr,
            kind: "own", title: e.title, date: dateStr,
            startTime: e.startTime, endTime: e.endTime, s: s, e: Math.max(end, s + 15),
            allDay: e.allDay, type: "own", typeLabel: "Event",
            location: e.location || "", calendar: e.calendar || "",
            description: e.description || "", evt: e
        }
    }

    function _classItem(c) {
        const s = Dates.minutesOf(c.startTime)
        return {
            key: "class:" + c.id + ":" + c.start,
            kind: "class", title: c.title, date: c.startDate,
            startTime: c.startTime, endTime: c.endTime,
            s: s, e: Math.max(c.endDate > c.startDate ? 24 * 60 : Dates.minutesOf(c.endTime), s + 15),
            allDay: false, type: c.type, typeLabel: c.typeLabel || "Class",
            room: c.room || "", building: c.building || "", lecturer: c.lecturer || "",
            group: c.group || ""
        }
    }

    // Both layers of one day, all-day first, then by start
    function itemsForDate(dateStr) {
        Svc.CalendarService.events   // re-evaluate on refresh
        Svc.UsosService.classes
        const out = Svc.CalendarService.eventsForDate(dateStr).map(e => root._ownItem(e, dateStr))
        if (root.showClasses && root.usosOn)
            for (const c of Svc.UsosService.classesForDate(dateStr)) out.push(root._classItem(c))
        out.sort((a, b) => a.allDay !== b.allDay ? (a.allDay ? -1 : 1) : a.s - b.s)
        return out
    }

    // Hours shown on a time axis: 8–20, widened to fit the given days' items
    function hourRange(dayLists) {
        let from = 8, to = 20
        for (const list of dayLists)
            for (const it of list) {
                if (it.allDay) continue
                from = Math.min(from, Math.floor(it.s / 60))
                to   = Math.max(to, Math.ceil(it.e / 60))
            }
        return { from: Math.max(0, from), to: Math.min(24, to) }
    }

    // Side-by-side lanes for overlapping timed items (sorted by start):
    // [{ item, lane, lanes }]
    function laneLayout(items) {
        const out = []
        let cluster = [], clusterEnd = -1
        const flush = () => {
            const n = Math.max(...cluster.map(c => c.lane)) + 1
            for (const c of cluster) c.lanes = n
            cluster = []
        }
        for (const it of items) {
            if (cluster.length && it.s >= clusterEnd) { flush(); clusterEnd = -1 }
            const used = cluster.filter(c => c.item.e > it.s).map(c => c.lane)
            let lane = 0
            while (used.includes(lane)) lane++
            const entry = { item: it, lane: lane, lanes: 1 }
            cluster.push(entry)
            out.push(entry)
            clusterEnd = Math.max(clusterEnd, it.e)
        }
        if (cluster.length) flush()
        return out
    }

    function colorOf(item) {
        return item.kind === "own" ? Theme.accent : Colors.classColor(item.type)
    }

    function isPast(item) {
        return item.date < root.todayStr
            || (item.date === root.todayStr && !item.allDay && item.e <= root.nowMinutes)
    }

    function isNow(item) {
        return item.date === root.todayStr && !item.allDay
            && item.s <= root.nowMinutes && root.nowMinutes < item.e
    }

    // ── NAVIGATION ────────────────────────────────────────────────────────────
    readonly property string rangeLabel: {
        const loc = Qt.locale("en_GB"), sel = Dates.parseDateStr(root.selectedDate)
        if (root.view === "month") return loc.toString(sel, "MMMM yyyy")
        const a = Dates.parseDateStr(Dates.mondayOf(root.selectedDate))
        const b = new Date(a); b.setDate(a.getDate() + 6)
        return loc.toString(a, a.getMonth() === b.getMonth() ? "d" : "d MMM") + " – "
             + loc.toString(b, "d MMM yyyy")
    }

    function selectDay(dateStr) {
        root.selectedDate = dateStr
        content.forceActiveFocus()
    }

    // Header arrows: a week in Week view, a month in Month view (same day, clamped)
    function step(dir) {
        if (root.view === "week") {
            root.selectedDate = Dates.moveDate(root.selectedDate, 7 * dir).dateStr
            return
        }
        const d = Dates.parseDateStr(root.selectedDate)
        const first = new Date(d.getFullYear(), d.getMonth() + dir, 1)
        const day = Math.min(d.getDate(), Dates.daysInMonth(first))
        root.selectedDate = Dates.cellDate(first.getFullYear(), first.getMonth(), day)
    }

    function goToday() { root.selectedDate = root.todayStr }

    // ── PANEL ─────────────────────────────────────────────────────────────────
    function openItem(item) {
        root.editing      = false
        root.selectedItem = item
        root.selectedDate = item.date
        content.forceActiveFocus()
    }

    function closePanel() {
        root.editing      = false
        root.editingEvent = null
        root.selectedItem = null
        content.forceActiveFocus()
    }

    function newEvent() {
        root.selectedItem = null
        root.editingEvent = null
        root.editing      = true
        panel.editor.reset(root.selectedDate)
    }

    function editEvent(evt) {
        root.selectedItem = null
        root.editingEvent = evt
        root.editing      = true
        panel.editor.resetForEdit(evt)
    }

    function deleteEvent(evt) {
        Svc.CalendarService.deleteEvent(evt)
        root.closePanel()
    }

    // An edit patches the event in place (same id, untouched fields kept)
    function saveEvent(title, startDt, endDt, loc, desc, cal) {
        const isAllDay = startDt.indexOf(" ") === -1
        if (root.editingEvent !== null)
            Svc.CalendarService.updateEvent(root.editingEvent, title, startDt, endDt, isAllDay, loc, desc, cal)
        else
            Svc.CalendarService.createEvent(title, startDt, endDt, isAllDay, loc, desc, cal)
        root.closePanel()
    }

    // Hiding the class layer also drops a class from the panel
    onShowClassesChanged: if (!showClasses && selectedItem && selectedItem.kind === "class") closePanel()

    function close() { root.visible = false }

    // ── OPENING ───────────────────────────────────────────────────────────────
    // Opens on a given day ("yyyy-MM-dd"); applied on show, after the reset to today
    function openAt(dateStr) {
        root.openDate = dateStr
        if (root.visible) root._applyOpenDate()
        else              root.visible = true
    }

    function _applyOpenDate() {
        if (root.openDate === "") return
        root.selectedDate = root.openDate
        root.openDate     = ""
        root.requestActivate()
    }

    function _reset() {
        root.nowMs        = Date.now()
        root.view         = "week"
        root.selectedDate = root.todayStr
        root.searchQuery  = ""
        root.closePanel()
    }

    // A freshly created window may report visible=true twice, so the reset runs once
    property bool _shown: false

    onVisibleChanged: {
        if (!visible) { _shown = false; return }
        if (_shown) return
        _shown = true
        _reset()
        _applyOpenDate()
        Svc.CalendarService.ensureFresh()
        if (usosOn) Svc.UsosService.ensureFresh()
        requestActivate()
        Qt.callLater(() => content.forceActiveFocus())
    }

    // The fill is square on purpose: Hyprland rounds and blurs the window itself
    // (rules.lua, rounding 20), so fill and blur share one edge, as in Settings.
    // The outline is drawn on top, on that edge.
    Rectangle {
        anchors.fill: parent
        color: Colors.bg

        // Scaled as a whole: text and shapes stay sharp under the transform
        FocusScope {
            id: content
            width:           parent.width / root.uiScale
            height:          parent.height / root.uiScale
            scale:           root.uiScale
            transformOrigin: Item.TopLeft
            focus:           true

            Keys.onPressed: event => {
                const step = ({ [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -7, [Qt.Key_Down]: 7 })[event.key]
                if (step !== undefined && root.searchQuery === "" && !root.editing) {
                    root.selectedDate = Dates.moveDate(root.selectedDate, step).dateStr
                    event.accepted = true
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    const items = root.itemsForDate(root.selectedDate)
                    if (items.length > 0 && !root.editing && root.searchQuery === "") root.openItem(items[0])
                    event.accepted = true
                } else if (event.key === Qt.Key_Escape) {
                    if (root.editing || root.selectedItem) root.closePanel()
                    else if (root.searchQuery !== "") { root.searchQuery = ""; content.forceActiveFocus() }
                    else root.close()
                    event.accepted = true
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                CalendarHeader {
                    Layout.fillWidth: true
                    menu: root
                    onDragStarted: root.startSystemMove()
                }

                // ── BODY ──────────────────────────────────────────────────────
                Item {
                    Layout.fillWidth:  true
                    Layout.fillHeight: true
                    clip: true

                    TapHandler { onTapped: content.forceActiveFocus() }

                    WeekView {
                        anchors.fill: parent
                        menu:    root
                        opacity: root.view === "week" && root.searchQuery === "" ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
                    }

                    MonthView {
                        anchors.fill: parent
                        menu:    root
                        opacity: root.view === "month" && root.searchQuery === "" ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
                    }

                    // Search lists matching own events, with edit and delete
                    EventList {
                        anchors.fill: parent
                        selectedDate: root.selectedDate
                        searchQuery:  root.searchQuery
                        opacity: root.searchQuery !== "" ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
                        onEditRequested:   evt => root.editEvent(evt)
                        onDeleteRequested: evt => Svc.CalendarService.deleteEvent(evt)
                    }

                    DetailPanel {
                        id: panel
                        anchors { top: parent.top; right: parent.right; bottom: parent.bottom; margins: 10 }
                        menu: root
                        z:    10
                    }
                }

                SyncFooter {
                    Layout.fillWidth: true
                    menu: root
                }
            }
        }
    }

    // On top, so Ctrl+wheel zooms before any list scrolls; other wheel events pass
    Item {
        anchors.fill: parent

        WheelHandler {
            acceptedModifiers: Qt.ControlModifier
            // By the delta: touchpads send many small steps per gesture
            onWheel: event => { if (event.angleDelta.y !== 0) root.zoomBy(Math.pow(1.1, event.angleDelta.y / 120)) }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius:       20
        color:        "transparent"
        border.width: 1
        border.color: Theme.border
    }
}
