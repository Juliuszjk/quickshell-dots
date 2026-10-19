import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Wayland
import "../../../theme.js" as Theme
import "../services"
import "../components"
import "../editor"
import "../../../utils"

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

    onVisibleChanged: {
        if (visible) {
            _resetCalendarState()
            Qt.callLater(function() { monthPanel.forceActiveFocus() })
        }
    }

    CalendarEngine {
        id: engine
        onEventsLoaded: {}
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
                        engine: engine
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
                        engine: engine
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
                    engine: engine
                    onNewEventRequested: {
                        editor.reset(root.selectedDate)
                        root.showEditor = true
                    }
                    onHardRefreshRequested: engine.hardRefresh()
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

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.border
                    visible: !root.showEditor
                }

                EventList {
                    id: eventList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !root.showEditor
                    engine: engine
                    selectedDate: root.selectedDate
                    searchQuery: root.searchQuery
                    onEditRequested: function(evt) {
                        root.editingEvent = evt
                        editor.resetForEdit(evt)
                        root.showEditor = true
                    }
                    onDeleteRequested: function(evt) {
                        engine.deleteEvent(evt)
                    }
                }

                EventEditor {
                    id: editor
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.showEditor
                    availableCalendars: Calendars.writableFromEvents(engine.events)
                    onAccepted: function(title, startDt, endDt, loc, desc, cal) {
                        const isAllDay = startDt.indexOf(" ") === -1
                        if (root.editingEvent !== null) {
                            engine.deleteEvent(root.editingEvent)
                            Qt.callLater(function() {
                                engine.createEvent(title, startDt, endDt, isAllDay, loc, desc, cal)
                            })
                            root.editingEvent = null
                        } else {
                            engine.createEvent(title, startDt, endDt, isAllDay, loc, desc, cal)
                        }
                        root.showEditor = false
                    }
                    onCancelled: root.showEditor = false
                }
            }
        }
    }
}
