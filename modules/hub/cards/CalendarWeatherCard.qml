import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../components" as Lib
import "../../../services" as Svc
import "../../calendar/services" as CalendarSvc
import "../../../theme.js" as Theme
import "../../../utils"
import "../../../components/widgets"

// CalendarWeatherCard — Hub card that combines:
//   • Left column: day name, day number, weather icon + temp + description
//   • Right column: month name + DayGrid with event dots
//   • Below (conditional): events for the selected day from Google Calendar
//
// NOTE: This card instantiates its own CalendarEngine (separate from CalendarMenu).
// This is intentional — the Hub card is a lightweight read-only view that refreshes
// independently. A shared singleton engine would require moving state to shell.qml.
//
// Clicking anywhere opens the full CalendarMenu and closes the Hub.

Lib.Card {
    id: root

    signal closeRequested()

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property var intervals: ({
        clock:   60000,     // how often `now` is refreshed (ms) — drives date display
        weather: 1800000    // weather script poll interval (ms, 30 min)
    })

    readonly property var cmds: ({
        weather: ["bash", "-lc", "~/.config/quickshell/utils/scripts/weather.sh current"]
    })

    readonly property var misc: ({
        fallbackIcon: "󰖐",   // glyph shown when weather data is unavailable
        fallbackTemp: "--°",
        fallbackDesc: "—",
        eventIcon:    "󰃭",   // calendar glyph shown next to each today-event
        maxEventLines: 3,    // max events shown in the today-events section
        weatherDescLines: 3  // max lines for weather description text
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
        root.displayEvents = engine.ready ? engine.eventsForDate(root.selectedDate) : []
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
            engine.refresh()
        }
    }

    // ── ENGINE ────────────────────────────────────────────────────────────────
    CalendarSvc.CalendarEngine {
        id: engine
        onEventsLoaded: root._refreshDisplayEvents()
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

    // ── WEATHER POLLER ────────────────────────────────────────────────────────
    Svc.CommandPoll {
        id:       weather
        running:  root.active && root.visible
        interval: root.intervals.weather
        command:  root.cmds.weather
        parse: function(out) {
            try {
                const d = JSON.parse(String(out))
                return {
                    temp:  d.temp  ?? "--",
                    feels: d.feels ?? "--",
                    icon:  d.icon  ?? root.misc.fallbackIcon,
                    desc:  d.desc  ?? root.misc.fallbackDesc,
                    humid: d.humid ?? "--",
                    wind:  d.wind  ?? "--",
                    city:  d.city  ?? ""
                }
            } catch(e) {
                return { temp: "--", feels: "--", icon: root.misc.fallbackIcon,
                         desc: "Error", humid: "--", wind: "--", city: "" }
            }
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

                // Weather icon + temp + description
                RowLayout {
                    spacing:          5
                    Layout.topMargin: 14
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter

                    Text {
                        text:           weather.value ? weather.value.icon : root.misc.fallbackIcon
                        font.family:    Theme.iconFont
                        font.pixelSize: 15
                        color:          Theme.accent
                    }
                    Text {
                        text:           weather.value ? weather.value.temp + "°" : root.misc.fallbackTemp
                        font.family:    Theme.textFont
                        font.pixelSize: 13
                        font.weight:    600
                        color:          Theme.fgMain
                    }
                    Text {
                        text:           "•"
                        font.pixelSize: 10
                        color:          Theme.fgMuted
                        opacity:        0.4
                    }
                    Text {
                        text:             weather.value ? weather.value.desc : root.misc.fallbackDesc
                        font.family:      Theme.textFont
                        font.pixelSize:   13
                        font.weight:      500
                        color:            Theme.fgMuted
                        wrapMode:         Text.WordWrap
                        elide:            Text.ElideRight
                        maximumLineCount: root.misc.weatherDescLines
                        Layout.fillWidth: true
                    }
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
                    hasEvents:        dateStr => engine.events.some(e => e.startDate === dateStr)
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
