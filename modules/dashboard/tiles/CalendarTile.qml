import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"
import "../../../components/widgets"
import "../shared" as Shared

// CalendarTile — month grid with event dots (CalendarService), after Caelestia's
// dashboard calendar, and the selected day's events below it (the next upcoming
// ones when that day is empty). Arrow keys move the selection, Enter or a click
// on a day asks for the full calendar menu on that day. Chevrons or the wheel
// change the month, the title returns to today.

Shared.Tile {
    id: root

    property bool   active:       true
    property var    viewMonth:    root._thisMonth()
    property string selectedDate: Dates.todayStr()

    signal dayClicked(string dateStr)

    readonly property int maxEvents: 3
    readonly property int eventRowH: 22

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

    // Back to today whenever the Dashboard opens
    onActiveChanged: if (active) root.goToday()

    // ── EVENTS ────────────────────────────────────────────────────────────────
    // The selected day's events, or the next ones after it when that day is empty
    readonly property var dayEvents: {
        Svc.CalendarService.events   // re-evaluate on refresh
        return Svc.CalendarService.eventsForDate(root.selectedDate)
    }
    readonly property bool showingUpcoming: dayEvents.length === 0
    readonly property var shownEvents: showingUpcoming
        ? Svc.CalendarService.events.filter(e => e.startDate > root.selectedDate).slice(0, root.maxEvents)
        : dayEvents.slice(0, root.maxEvents)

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
        spacing: 4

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

        DayGrid {
            id: grid
            Layout.fillWidth: true
            sixWeeks:        true
            viewMonth:       root.viewMonth
            selectedDate:    root.selectedDate
            hasEvents:       dateStr => Svc.CalendarService.eventsForDate(dateStr).length > 0
            onDateClicked:   dateStr => root.dayClicked(dateStr)
            onMoveSelection: delta => root.moveSelection(delta)

            Keys.onReturnPressed: root.dayClicked(root.selectedDate)
            Keys.onEnterPressed:  root.dayClicked(root.selectedDate)
        }

        Separator { Layout.topMargin: 4 }

        // ── EVENT LIST ────────────────────────────────────────────────────────
        // Fixed height, so moving the selection doesn't resize the drawer
        Text {
            Layout.fillWidth: true
            Layout.topMargin: 2
            text: root.showingUpcoming
                ? (root.shownEvents.length > 0 ? "Upcoming" : "No events")
                : Svc.CalendarService.formatDateLabel(root.selectedDate)
                  + (root.dayEvents.length > root.maxEvents ? "  ·  +" + (root.dayEvents.length - root.maxEvents) + " more" : "")
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.weight:    600
            color:          Theme.fgMuted
        }

        Item {
            Layout.fillWidth:       true
            Layout.preferredHeight: root.maxEvents * root.eventRowH

            Column {
                anchors.fill: parent

                Repeater {
                    model: root.shownEvents

                    Rectangle {
                        id: evRow
                        required property var modelData

                        width:  parent.width
                        height: root.eventRowH
                        radius: 8
                        color:  evHover.hovered ? Theme.subtleFillHover : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
                            spacing: 8

                            Rectangle {
                                Layout.preferredWidth:  3
                                Layout.preferredHeight: 14
                                radius: 2
                                color:  Theme.accent
                            }
                            Text {
                                // Upcoming events carry their date, the selected day's only the time
                                text: root.showingUpcoming
                                    ? Svc.CalendarService.formatDateLabel(evRow.modelData.startDate)
                                      + (evRow.modelData.allDay ? "" : " " + evRow.modelData.startTime)
                                    : (evRow.modelData.allDay ? "All day" : evRow.modelData.startTime)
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
                                color:          Theme.fgMain
                            }
                        }

                        HoverHandler { id: evHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler   { onTapped: root.dayClicked(evRow.modelData.startDate) }
                    }
                }
            }
        }
    }

    WheelHandler {
        onWheel: (event) => root.shiftMonth(event.angleDelta.y > 0 ? -1 : 1)
    }
}
