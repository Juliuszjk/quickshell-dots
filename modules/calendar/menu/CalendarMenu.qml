import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Wayland
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../components"
import "../editor"
import "../../../utils"
import "../../../components/widgets"

// CalendarMenu — full-screen overlay with the month grid on the left and the
// event list / editor on the right. Data and actions come from CalendarService.

PanelWindow {
    id: root

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.namespace:     "calendar-menu"

    focusable: true

    Shortcut { sequence: "Escape"; onActivated: root.visible = false }

    readonly property int cardW: 820
    readonly property int cardH: 560
    readonly property int cardX: (Screen.width - cardW) / 2
    readonly property int cardY: (Screen.height - cardH) / 2

    property var    viewMonth:    new Date()
    property string selectedDate: Dates.todayStr()
    property string searchQuery:  ""
    property bool   showEditor:   false
    property var    editingEvent: null
    property string openDate:     ""   // day requested by openAt(), applied on show

    function _prevMonth() {
        const d = new Date(viewMonth)
        d.setDate(1)
        d.setMonth(d.getMonth() - 1)
        viewMonth = d
    }

    function _nextMonth() {
        const d = new Date(viewMonth)
        d.setDate(1)
        d.setMonth(d.getMonth() + 1)
        viewMonth = d
    }

    function _moveSelection(deltaDays) {
        const moved = Dates.moveDate(selectedDate, deltaDays)
        selectedDate = moved.dateStr
        if (moved.month.getMonth() !== viewMonth.getMonth()
            || moved.month.getFullYear() !== viewMonth.getFullYear()) {
            viewMonth = moved.month
        }
        showEditor  = false
        searchQuery = ""
    }

    function _resetCalendarState() {
        const today = new Date()
        viewMonth    = new Date(today.getFullYear(), today.getMonth(), 1)
        selectedDate = Dates.todayStr()
        searchQuery  = ""
        showEditor   = false
        editingEvent = null
    }

    // Opens on a given day ("yyyy-MM-dd"); applied on show, after the reset to today
    function openAt(dateStr) {
        openDate = dateStr
        if (visible) _applyOpenDate()
        else         visible = true
    }

    function _applyOpenDate() {
        if (openDate === "") return
        const d = Dates.parseDateStr(openDate)
        viewMonth    = new Date(d.getFullYear(), d.getMonth(), 1)
        selectedDate = openDate
        openDate     = ""
    }

    // A freshly created window reports visible=true twice (on show and once it's
    // mapped), so the reset runs only on the first one
    property bool _shown: false

    onVisibleChanged: {
        if (!visible) { _shown = false; return }
        if (_shown) return
        _shown = true
        _resetCalendarState()
        _applyOpenDate()
        Svc.CalendarService.ensureFresh()
        Qt.callLater(function() { monthPanel.forceActiveFocus() })
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.visible = false
    }

    Rectangle {
        x: root.cardX; y: root.cardY
        width: root.cardW; height: root.cardH
        color: Theme.bgCard; radius: 16
        layer.enabled: true
        layer.effect: DropShadow {
            radius: 48; samples: 64; verticalOffset: 20
            color: Qt.rgba(0, 0, 0, 0.55)
        }
    }

    Rectangle {
        id: card
        x: root.cardX
        y: root.cardY
        width: root.cardW
        height: root.cardH
        color: Theme.bgCard
        radius: 16
        border.width: 1
        border.color: Theme.border
        clip: true

        MouseArea { anchors.fill: parent; onClicked: {} }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.preferredWidth: 340
                Layout.fillHeight: true
                color: "transparent"

                ColumnLayout {
                    anchors { fill: parent }
                    spacing: 0

                    MonthGrid {
                        id: monthPanel
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        viewMonth: root.viewMonth
                        selectedDate: root.selectedDate
                        onPrevMonth: root._prevMonth()
                        onNextMonth: root._nextMonth()
                        onDateSelected: function(dateStr) {
                            root.selectedDate = dateStr
                            root.showEditor = false
                            root.searchQuery = ""
                        }
                        onMoveSelection: function(delta) { root._moveSelection(delta) }
                    }

                    SyncStatusRow {
                        Layout.fillWidth: true
                        Layout.leftMargin: 20
                        Layout.rightMargin: 20
                        Layout.bottomMargin: 20
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                EventListHeader {
                    Layout.fillWidth: true
                    visible: !root.showEditor
                    selectedDate: root.selectedDate
                    searchQuery: root.searchQuery
                    onNewEventRequested: {
                        editor.reset(root.selectedDate)
                        root.showEditor = true
                    }
                    onHardRefreshRequested: Svc.CalendarService.hardRefresh()
                }

                SearchBar {
                    Layout.fillWidth: true
                    Layout.leftMargin: 20
                    Layout.rightMargin: 20
                    Layout.bottomMargin: 8
                    visible: !root.showEditor
                    query: root.searchQuery
                    onSearchChanged: function(q) { root.searchQuery = q }
                }

                Separator {
                    visible: !root.showEditor
                }

                EventList {
                    id: eventList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !root.showEditor
                    selectedDate: root.selectedDate
                    searchQuery: root.searchQuery
                    onEditRequested: function(evt) {
                        root.editingEvent = evt
                        editor.resetForEdit(evt)
                        root.showEditor = true
                    }
                    onDeleteRequested: function(evt) {
                        Svc.CalendarService.deleteEvent(evt)
                    }
                }

                EventEditor {
                    id: editor
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.showEditor
                    availableCalendars: Calendars.writableFromEvents(Svc.CalendarService.events)
                    onAccepted: function(title, startDt, endDt, loc, desc, cal) {
                        const isAllDay = startDt.indexOf(" ") === -1
                        if (root.editingEvent !== null) {
                            Svc.CalendarService.deleteEvent(root.editingEvent)
                            Qt.callLater(function() {
                                Svc.CalendarService.createEvent(title, startDt, endDt, isAllDay, loc, desc, cal)
                            })
                            root.editingEvent = null
                        } else {
                            Svc.CalendarService.createEvent(title, startDt, endDt, isAllDay, loc, desc, cal)
                        }
                        root.showEditor = false
                    }
                    onCancelled: root.showEditor = false
                }
            }
        }
    }
}
