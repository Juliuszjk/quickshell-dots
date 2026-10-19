import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"
import "../../../components/widgets"

// CalendarWeatherCard — Hub card that combines:
//   • Left column: day name, day number, weather for that day (icon, temp, description)
//   • Right column: month name + DayGrid with event dots
//   • Below (conditional): events for the selected day from Google Calendar
//
// Events come from the shared CalendarService (same data as the CalendarMenu) and
// weather from the shared Weather service; both refresh when the Hub opens.
//
// Clicking anywhere opens the full CalendarMenu and closes the Hub.

Lib.Card {
    id: root

    signal closeRequested()

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property var intervals: ({
        clock: 60000    // how often `now` is refreshed (ms) — drives date display
    })

    readonly property var misc: ({
        fallbackIcon: "󰖐",   // glyph shown when weather data is unavailable
        fallbackTemp: "--°",
        fallbackDesc: "—",
        eventIcon:    "󰃭",   // calendar glyph shown next to each today-event
        maxEventLines: 3,    // max events shown in the today-events section
        weatherDescLines: 2  // max lines for weather description text
    })

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool active: true
    property date now:    new Date()

    // Grid state: shown month and selected day ("yyyy-MM-dd")
    property var    viewMonth:    new Date(now.getFullYear(), now.getMonth(), 1)
    property string selectedDate: Dates.todayStr()

    // Events for the currently selected calendar day
    property var displayEvents: []

    onSelectedDateChanged: _refreshDisplayEvents()

    function _refreshDisplayEvents() {
        root.displayEvents = Svc.CalendarService.ready ? Svc.CalendarService.eventsForDate(root.selectedDate) : []
    }

    function _moveSelection(deltaDays) {
        const moved = Dates.moveDate(root.selectedDate, deltaDays)
        root.selectedDate = moved.dateStr
        if (moved.month.getMonth() !== root.viewMonth.getMonth()
            || moved.month.getFullYear() !== root.viewMonth.getFullYear())
            root.viewMonth = moved.month
    }

    function _resetCalendarState() {
        root.now          = new Date()
        root.viewMonth    = new Date(root.now.getFullYear(), root.now.getMonth(), 1)
        root.selectedDate = Dates.todayStr()
        calendarGrid.forceActiveFocus()
        _refreshDisplayEvents()
    }

    // Reset selection and refresh calendar whenever the Hub is opened
    onActiveChanged: {
        if (active) {
            _resetCalendarState()
            Svc.CalendarService.refresh()
            Svc.Weather.refresh()
        }
    }

    // ── DATA ──────────────────────────────────────────────────────────────────
    // Weather for the selected day: live conditions today, the forecast after that
    readonly property var weather: {
        if (root.selectedDate === Dates.todayStr()) return Svc.Weather.current
        const d = Svc.Weather.forecast.find(f => f.date === root.selectedDate)
        return d ? { icon: Svc.Weather.iconForId(d.id, true),
                     temp: d.temp_max + "°/" + d.temp_min,
                     desc: d.desc } : null
    }

    Connections {
        target: Svc.CalendarService
        function onEventsLoaded() { root._refreshDisplayEvents() }
    }

    // Refresh `now` so the date display stays current across midnight
    Timer {
        interval:         root.intervals.clock
        repeat:           true
        running:          root.active && root.visible
        triggeredOnStart: true
        onTriggered: {
            root.now = new Date()
            if (root.selectedDate === Dates.todayStr())
                root._refreshDisplayEvents()
        }
    }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        spacing: 12
        width:   parent.width

        // Date + calendar row
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            // Left: day name, day number, weather summary (follows grid selection)
            ColumnLayout {
                Layout.fillWidth:      true
                Layout.preferredWidth: 1
                spacing: 0

                Text {
                    text: Qt.formatDate(Dates.parseDateStr(root.selectedDate), "ddd").toUpperCase()
                    font.family:      Theme.textFont
                    font.pixelSize:   20
                    font.weight:      600
                    color:            Theme.fgMain
                    Layout.alignment: Qt.AlignHCenter
                }
                Text {
                    text: Qt.formatDate(Dates.parseDateStr(root.selectedDate), "d")
                    font.family:      Theme.textFont
                    font.pixelSize:   54
                    font.weight:      800
                    color:            Theme.fgMain
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: -8
                }

                // Weather icon + temp, description below (wraps inside this column)
                RowLayout {
                    spacing:          5
                    Layout.topMargin: 14
                    Layout.alignment: Qt.AlignHCenter

                    Text {
                        text:           root.weather?.icon ?? root.misc.fallbackIcon
                        font.family:    Theme.iconFont
                        font.pixelSize: 15
                        color:          Theme.accent
                    }
                    Text {
                        text:           root.weather ? root.weather.temp + "°" : root.misc.fallbackTemp
                        font.family:    Theme.textFont
                        font.pixelSize: 13
                        font.weight:    600
                        color:          Theme.fgMain
                    }
                }
                Text {
                    text:                  root.weather?.desc ?? root.misc.fallbackDesc
                    font.family:           Theme.textFont
                    font.pixelSize:        12
                    font.weight:           500
                    color:                 Theme.fgMuted
                    horizontalAlignment:   Text.AlignHCenter
                    wrapMode:              Text.WordWrap
                    elide:                 Text.ElideRight
                    maximumLineCount:      root.misc.weatherDescLines
                    Layout.fillWidth:      true
                    Layout.preferredWidth: 0
                    Layout.topMargin:      2
                    Layout.rightMargin:    Theme.gapCard
                }
            }

            // Right: month name + calendar grid (raised so it receives clicks above the card MouseArea)
            ColumnLayout {
                Layout.alignment: Qt.AlignTop | Qt.AlignRight
                spacing: 6
                z: 1

                Text {
                    text: Qt.formatDate(root.viewMonth, "MMM").toUpperCase()
                    font.family:        Theme.textFont
                    font.pixelSize:     13
                    font.weight:        800
                    font.letterSpacing: 2.0
                    color:              Theme.accent
                    Layout.alignment:   Qt.AlignRight
                }
                DayGrid {
                    id:               calendarGrid
                    compact:          true
                    Layout.alignment: Qt.AlignRight
                    viewMonth:        root.viewMonth
                    selectedDate:     root.selectedDate
                    hasEvents:        dateStr => Svc.CalendarService.events.some(e => e.startDate === dateStr)
                    onDateClicked:    dateStr => root.selectedDate = dateStr
                    onMoveSelection:  delta => root._moveSelection(delta)
                }
            }
        }

        // Selected-day events section — hidden when there are no events.
        ColumnLayout {
            Layout.fillWidth: true
            spacing:  8
            opacity:  (root.displayEvents && root.displayEvents.length > 0) ? 1.0 : 0.0
            enabled:  opacity > 0
            Behavior on opacity { NumberAnimation { duration: 200 } }

            Separator {}

            Repeater {
                model: root.displayEvents
                    ? root.displayEvents.slice(0, root.misc.maxEventLines)
                    : []
                RowLayout {
                    spacing:          8
                    Layout.fillWidth: true

                    Text {
                        text:           root.misc.eventIcon
                        font.family:    Theme.iconFont
                        font.pixelSize: 15
                        color:          Theme.accent
                    }
                    Text {
                        text:             (modelData.allDay || !modelData.startTime)
                                          ? modelData.title
                                          : modelData.startTime + "  " + modelData.title
                        font.family:      Theme.textFont
                        font.pixelSize:   14
                        color:            Theme.fgMain
                        elide:            Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }

    MouseArea {
        parent:       root
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        onPressed: (mouse) => {
            const pt = calendarGrid.mapFromItem(this, mouse.x, mouse.y)
            if (calendarGrid.contains(pt))
                mouse.accepted = false
        }
        onClicked: (mouse) => {
            const pt = calendarGrid.mapFromItem(this, mouse.x, mouse.y)
            if (calendarGrid.contains(pt))
                return
            root.closeRequested()
            Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.global('quickshell:calendarToggle')"])
        }
    }
}
