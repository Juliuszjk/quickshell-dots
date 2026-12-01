import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"
import "../../../components/widgets"
import "../shared" as Shared

// CalendarTile — month grid with dots for the user's own (Google) events, a quiet
// strip for the USOS timetable (the class now with time left, or the next one) and
// the next own events below it (layout "B2"). A click on the strip slides the
// following classes down over the events list. Arrow keys move the selection,
// Enter or a click on a day asks for the calendar window on that day. Chevrons or
// the wheel change the month, the title returns to today. The height never
// changes, whatever the strip or the list show, so the drawer keeps its size.

Shared.Tile {
    id: root

    property bool   active:       true
    property var    viewMonth:    root._thisMonth()
    property string selectedDate: Dates.todayStr()
    // The following classes, slid over the events list (strip click; Esc and
    // closing the Dashboard fold it back)
    property bool   panelOpen:    false

    signal dayClicked(string dateStr)

    readonly property int eventRowH: 22
    readonly property int stripH:    34
    readonly property int captionH:  16
    readonly property int gap:       4
    readonly property int listRows:  3
    // Strip, caption and list together; fixed, so the tile height never moves
    readonly property int lowerH: stripH + gap + captionH + gap + listRows * eventRowH
    // Without USOS the strip's room goes to the list
    readonly property int maxEvents: usosOn ? listRows
        : Math.floor((lowerH - captionH - gap) / eventRowH)
    // "+N more" counts own events this many days ahead
    readonly property int moreDays: 30

    implicitWidth:  300
    implicitHeight: column.implicitHeight + Theme.padCard * 2

    function _thisMonth() {
        const n = new Date()
        return new Date(n.getFullYear(), n.getMonth(), 1)
    }

    function shiftMonth(delta) {
        root.viewMonth = new Date(root.viewMonth.getFullYear(), root.viewMonth.getMonth() + delta, 1)
    }

    function moveSelection(deltaDays) {
        const moved = Dates.moveDate(root.selectedDate, deltaDays)
        root.selectedDate = moved.dateStr
        if (moved.month.getTime() !== root.viewMonth.getTime())
            root.viewMonth = moved.month
    }

    function goToday() {
        root.viewMonth    = root._thisMonth()
        root.selectedDate = Dates.todayStr()
    }

    function closePanel() { root.panelOpen = false }

    function _dateOf(ms) {
        const d = new Date(ms)
        return Dates.cellDate(d.getFullYear(), d.getMonth(), d.getDate())
    }

    // "Tomorrow 8:30", "Fri 4 Dec 18:00"
    function _whenLabel(dateStr, hhmm) {
        return Svc.CalendarService.formatDateLabel(dateStr) + (hhmm ? " " + Dates.shortTime(hhmm) : "")
    }

    // Back to today whenever the Dashboard opens; the class panel folds on close
    onActiveChanged: {
        if (active) {
            root.goToday()
            root.nowMs = Date.now()
            Svc.UsosService.ensureFresh()
        } else {
            root.panelOpen = false
        }
    }

    // ── CLOCK ─────────────────────────────────────────────────────────────────
    // One tick per minute, on the minute, only while the Dashboard shows the tile
    property real nowMs: Date.now()
    Timer {
        running:  root.active
        repeat:   true
        interval: 60050 - root.nowMs % 60000
        onTriggered: root.nowMs = Date.now()
    }

    // ── CLASSES ───────────────────────────────────────────────────────────────
    readonly property bool usosOn: Svc.UsosService.configured

    // The class running now, the next one, and whether today has any
    readonly property var classNow: {
        const list = Svc.UsosService.classes || []
        const now = root.nowMs, today = root._dateOf(now)
        let cur = null, next = null, todayHas = false
        for (const c of list) {
            if (c.startDate === today) todayHas = true
            if (c.start <= now && now < c.end) { if (!cur) cur = c }
            else if (c.start > now && (!next || c.start < next.start)) next = c
        }
        return { cur: cur, next: next, todayHas: todayHas, today: today }
    }

    // What the panel lists: the rest of today, or the next day with classes
    readonly property var laterClasses: {
        Svc.UsosService.classes   // re-evaluate on refresh
        if (!root.usosOn) return { label: "", items: [] }
        const now = root.nowMs, info = root.classNow
        const rest = Svc.UsosService.classesForDate(info.today).filter(c => c.start > now)
        if (rest.length > 0) return { label: "Later today", items: rest }
        if (!info.next) return { label: "", items: [] }
        return {
            label: Svc.CalendarService.formatDateLabel(info.next.startDate),
            items: Svc.UsosService.classesForDate(info.next.startDate)
        }
    }
    readonly property bool canExpand: laterClasses.items.length > 0
    onCanExpandChanged: if (!canExpand) root.panelOpen = false

    readonly property bool   during:    classNow.cur !== null
    readonly property var    stripItem: classNow.cur || classNow.next
    readonly property color  stripTint: stripItem ? Colors.classColor(stripItem.type) : Theme.fgMuted

    readonly property string stripTag: {
        const info = root.classNow
        if (info.cur) return "Class"
        if (info.next) return info.next.startDate === info.today || info.todayHas ? "Next class" : "No classes today"
        if ((Svc.UsosService.classes || []).length > 0 || Svc.UsosService.ready) return "No upcoming classes"
        return Svc.UsosService.loading ? "Loading plan…" : "Plan unavailable"
    }
    readonly property string stripRight: {
        const info = root.classNow, now = root.nowMs
        if (info.cur) return Dates.durationLabel(Math.ceil((info.cur.end - now) / 60000)) + " left"
        if (!info.next) return ""
        if (info.next.startDate === info.today)
            return "in " + Dates.durationLabel(Math.ceil((info.next.start - now) / 60000))
        return root._whenLabel(info.next.startDate, info.next.startTime)
    }
    readonly property real stripProgress: root.during
        ? Math.max(0, Math.min(1, (root.nowMs - classNow.cur.start) / (classNow.cur.end - classNow.cur.start)))
        : 0

    // ── OWN EVENTS ────────────────────────────────────────────────────────────
    // Own Google events from now on: timed ones drop out once they end, all-day
    // ones (multi-day too) at the end of their last day
    readonly property var ownUpcoming: {
        const horizon = Dates.moveDate(root._dateOf(root.nowMs), root.moreDays).dateStr
        return Svc.CalendarService.events.filter(e => e.startDate <= horizon && e.end > root.nowMs)
    }
    readonly property var shownEvents: ownUpcoming.slice(0, root.maxEvents)

    // ── CHEVRON ───────────────────────────────────────────────────────────────
    component Chevron: Rectangle {
        property string glyph: ""
        signal tapped()

        Layout.preferredWidth:  28
        Layout.preferredHeight: 28
        radius: 14
        color:  chevHover.hovered ? Theme.subtleFillHover : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }

        Text {
            anchors.centerIn: parent
            text:           parent.glyph
            font.family:    Theme.iconFont
            font.pixelSize: 16
            color:          Theme.accent
        }
        HoverHandler { id: chevHover; cursorShape: Qt.PointingHandCursor }
        TapHandler   { onTapped: parent.tapped() }
    }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        id: column
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.padCard }
        spacing: root.gap

        RowLayout {
            Layout.fillWidth: true

            Chevron { glyph: "󰅁"; onTapped: root.shiftMonth(-1) }

            Text {
                Layout.fillWidth:    true
                horizontalAlignment: Text.AlignHCenter
                text:           Dates.monthLabel(root.viewMonth)
                font.family:    Theme.textFont
                font.pixelSize: 14
                font.weight:    600
                color:          Theme.accent

                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler   { onTapped: root.goToday() }
            }

            Chevron { glyph: "󰅂"; onTapped: root.shiftMonth(1) }
        }

        // Dots mark only the user's own events; classes live in the strip
        DayGrid {
            id: grid
            Layout.fillWidth: true
            sixWeeks:        true
            rowHeight:       26
            cellSize:        26
            rowGap:          0
            viewMonth:       root.viewMonth
            selectedDate:    root.selectedDate
            hasEvents:       dateStr => Svc.CalendarService.eventsForDate(dateStr).length > 0
            onDateClicked:   dateStr => root.dayClicked(dateStr)
            onMoveSelection: delta => root.moveSelection(delta)

            Keys.onReturnPressed: root.dayClicked(root.selectedDate)
            Keys.onEnterPressed:  root.dayClicked(root.selectedDate)
        }

        // ── LOWER AREA ────────────────────────────────────────────────────────
        // Fixed height: the strip, then the events list, which the class panel covers
        Item {
            id: lower
            Layout.fillWidth:       true
            Layout.preferredHeight: root.lowerH

            // ── CLASS STRIP ───────────────────────────────────────────────────
            Rectangle {
                id: strip
                width:   parent.width
                height:  root.stripH
                radius:  10
                visible: root.usosOn
                color: stripHover.hovered && root.canExpand
                     ? (root.during ? Qt.alpha(root.stripTint, 0.16) : Theme.subtleFillHover)
                     : (root.during ? Qt.alpha(root.stripTint, 0.09) : Theme.subtleFill)
                Behavior on color { ColorAnimation { duration: 120 } }

                // Half-strength type edge while a class runs
                Rectangle {
                    x: 0; y: 6
                    width:   2
                    height:  parent.height - 12
                    radius:  1
                    visible: root.during
                    color:   Qt.alpha(root.stripTint, 0.5)
                }

                ColumnLayout {
                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                    spacing: 5

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text:                root.stripTag
                            font.family:         Theme.textFont
                            font.pixelSize:      11
                            font.weight:         700
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing:  0.6
                            color:               root.during ? root.stripTint : Theme.fgMuted
                        }
                        // Room right after the name, time left at the far end
                        Text {
                            Layout.fillWidth:    true
                            Layout.maximumWidth: Math.ceil(implicitWidth)   // layouts round down
                            visible:        root.stripItem !== null
                            text:           root.stripItem ? root.stripItem.title : ""
                            elide:          Text.ElideRight
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            font.weight:    500
                            color:          root.during ? Theme.fgMain : Theme.fgMuted
                        }
                        Text {
                            visible:        root.stripItem !== null && (root.stripItem.room || "") !== ""
                            text:           root.stripItem ? root.stripItem.room : ""
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            color:          Theme.fgMuted
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text:           root.stripRight
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            font.features:  { "tnum": 1 }
                            color:          Theme.fgMuted
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 3
                        visible: root.during
                        radius:  2
                        color:   Theme.bgItem

                        Rectangle {
                            width:  parent.width * root.stripProgress
                            height: parent.height
                            radius: 2
                            color:  Qt.alpha(root.stripTint, 0.7)
                        }
                    }
                }

                HoverHandler { id: stripHover; cursorShape: root.canExpand ? Qt.PointingHandCursor : Qt.ArrowCursor }
                TapHandler   { onTapped: if (root.canExpand) root.panelOpen = !root.panelOpen }
            }

            // ── MY EVENTS ─────────────────────────────────────────────────────
            Item {
                id: events
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height:  root.usosOn ? parent.height - root.stripH - root.gap : parent.height
                opacity: root.panelOpen ? 0 : 1
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutQuad } }

                RowLayout {
                    id: caption
                    width:   parent.width
                    height:  root.captionH
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: "My events"
                            + (root.ownUpcoming.length > root.maxEvents
                               ? "  ·  +" + (root.ownUpcoming.length - root.maxEvents) + " more" : "")
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.weight:    600
                        color:          Theme.fgMuted
                    }

                    // USOS unreachable: the saved plan stays, with its age
                    Rectangle {
                        visible: root.usosOn && Svc.UsosService.stale && Svc.UsosService.lastSync !== null
                        Layout.preferredHeight: root.captionH + 2
                        Layout.preferredWidth:  staleRow.implicitWidth + 14
                        radius:       height / 2
                        color:        Theme.subtleFill
                        border.width: 1
                        border.color: Theme.outline
                        opacity:      0.8

                        RowLayout {
                            id: staleRow
                            anchors.centerIn: parent
                            spacing: 4

                            Text {
                                text:           "󰅤"
                                font.family:    Theme.iconFont
                                font.pixelSize: 11
                                color:          Theme.fgMuted
                            }
                            Text {
                                text: "Plan from " + Dates.agoLabel(Svc.UsosService.lastSync, root.nowMs)
                                font.family:    Theme.textFont
                                font.pixelSize: 11
                                font.weight:    500
                                color:          Theme.fgMuted
                            }
                        }
                    }
                }

                Column {
                    anchors { top: caption.bottom; topMargin: root.gap; left: parent.left; right: parent.right }

                    Repeater {
                        model: root.shownEvents

                        Rectangle {
                            id: evRow
                            required property var modelData
                            // An event that already started (multi-day) shows as today
                            readonly property string day: {
                                const today = root._dateOf(root.nowMs)
                                return modelData.startDate < today ? today : modelData.startDate
                            }

                            width:  parent.width
                            height: root.eventRowH
                            radius: 8
                            color:  evHover.hovered ? Theme.subtleFillHover : "transparent"
                            Behavior on color { ColorAnimation { duration: 120 } }

                            RowLayout {
                                anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
                                spacing: 8

                                Rectangle {
                                    Layout.preferredWidth:  4
                                    Layout.preferredHeight: 14
                                    radius: 2
                                    color:  Theme.accent
                                }
                                Text {
                                    text: root._whenLabel(evRow.day,
                                                          evRow.modelData.allDay ? "" : evRow.modelData.startTime)
                                    font.family:    Theme.textFont
                                    font.pixelSize: 12
                                    font.weight:    600
                                    color:          Theme.accent
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text:           evRow.modelData.title
                                    elide:          Text.ElideRight
                                    font.family:    Theme.textFont
                                    font.pixelSize: 13
                                    font.weight:    600
                                    color:          Theme.fgMain
                                }
                            }

                            HoverHandler { id: evHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler   { onTapped: root.dayClicked(evRow.day) }
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: (root.captionH + root.gap) / 2
                    visible: root.shownEvents.length === 0
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Svc.CalendarService.ready ? "No upcoming events" : "Loading…"
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        color:          Theme.fgMuted
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible:        Svc.CalendarService.ready
                        text:           "Add one with Super+K"
                        font.family:    Theme.textFont
                        font.pixelSize: 11
                        color:          Theme.fgMuted
                        opacity:        0.7
                    }
                }
            }

            // ── CLASS PANEL ───────────────────────────────────────────────────
            // Slides down from under the strip and covers the events list; the
            // clip keeps it inside the list's area
            Item {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height:  parent.height - root.stripH - root.gap
                clip:    true
                visible: root.usosOn && (root.panelOpen || panel.y > -panel.height)

                Rectangle {
                    id: panel
                    width:  parent.width
                    height: parent.height
                    y:      root.panelOpen ? 0 : -height
                    radius: 10
                    color:  Theme.subtleFill
                    Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                    Text {
                        id: panelCaption
                        x:      8
                        width:  parent.width - 16
                        height: root.captionH + root.gap
                        verticalAlignment: Text.AlignVCenter
                        text: root.laterClasses.label
                            + (root.laterClasses.items.length > 0
                               ? "  ·  " + root.laterClasses.items.length
                                 + (root.laterClasses.items.length === 1 ? " class" : " classes") : "")
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.weight:    600
                        color:          Theme.fgMuted
                    }

                    ListView {
                        anchors { top: panelCaption.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
                        clip:           true
                        model:          root.laterClasses.items
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Rectangle {
                            id: clsRow
                            required property var modelData
                            readonly property color tint: Colors.classColor(modelData.type)

                            width:  ListView.view.width
                            height: root.eventRowH
                            radius: 8
                            color:  clsHover.hovered ? Theme.subtleFillHover : "transparent"
                            Behavior on color { ColorAnimation { duration: 120 } }

                            RowLayout {
                                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                spacing: 8

                                Rectangle {
                                    Layout.preferredWidth:  3
                                    Layout.preferredHeight: 14
                                    radius: 2
                                    color:  Qt.alpha(clsRow.tint, 0.5)
                                }
                                Text {
                                    text: Dates.shortTime(clsRow.modelData.startTime) + "–"
                                        + Dates.shortTime(clsRow.modelData.endTime)
                                    font.family:    Theme.textFont
                                    font.pixelSize: 12
                                    font.weight:    600
                                    font.features:  { "tnum": 1 }
                                    color:          Theme.fgMuted
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text:           clsRow.modelData.title
                                    elide:          Text.ElideRight
                                    font.family:    Theme.textFont
                                    font.pixelSize: 12
                                    font.weight:    500
                                    color:          Theme.fgMuted
                                }
                                Text {
                                    text:           clsRow.modelData.room || ""
                                    font.family:    Theme.textFont
                                    font.pixelSize: 12
                                    color:          Theme.fgMuted
                                    opacity:        0.8
                                }
                            }

                            HoverHandler { id: clsHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler   { onTapped: root.dayClicked(clsRow.modelData.startDate) }
                        }
                    }
                }
            }
        }
    }

    WheelHandler {
        onWheel: (event) => root.shiftMonth(event.angleDelta.y > 0 ? -1 : 1)
    }
}
