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

    readonly property color cBg:     Theme.bgPanel
    readonly property color cCard:   Theme.bgCard
    readonly property color cBgAlt:  Theme.bgItem
    readonly property color cFg:     Theme.fgMain
    readonly property color cMuted:  Theme.fgMuted
    readonly property color cBorder: Theme.border
    readonly property color cAccent: Theme.accent
    readonly property color cRed:    Theme.accentRed

    readonly property string fontText: "Inter"
    readonly property string fontIcon: "JetBrainsMono Nerd Font"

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
        color: root.cCard; radius: 16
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
        color: root.cCard
        radius: 16
        border.width: 1
        border.color: root.cBorder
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
                        fg: root.cFg
                        accent: root.cAccent
                        textOnAccent: Theme.textOnAccent
                        textPrimary: Theme.textPrimary
                        fontText: root.fontText
                        fontIcon: root.fontIcon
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
                        fg: root.cFg
                        accent: root.cAccent
                        red: root.cRed
                        fontText: root.fontText
                        fontIcon: root.fontIcon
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
                    fg: root.cFg
                    accent: root.cAccent
                    fgOnAccent: Theme.fgOnAccent
                    muted: root.cMuted
                    fontText: root.fontText
                    fontIcon: root.fontIcon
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
                    fg: root.cFg
                    accent: root.cAccent
                    borderColor: root.cBorder
                    muted: root.cMuted
                    fontText: root.fontText
                    fontIcon: root.fontIcon
                    onSearchChanged: function(q) { root.searchQuery = q }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: root.cBorder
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
                    fg: root.cFg
                    accent: root.cAccent
                    muted: root.cMuted
                    bgAlt: root.cBgAlt
                    borderColor: root.cBorder
                    red: root.cRed
                    fontText: root.fontText
                    fontIcon: root.fontIcon
                    onEditRequested: function(evt) {
                        root.editingEvent = evt
                        editor.resetForEdit(evt)
                        root.showEditor = true
                    }
                    onDeleteRequested: function(evt) {
                        engine.deleteEvent(evt.id, evt.title)
                    }
                }

                EventEditor {
                    id: editor
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.showEditor
                    availableCalendars: Calendars.writableFromEvents(engine.events)
                    bg: root.cCard
                    bgAlt: root.cBgAlt
                    fg: root.cFg
                    muted: root.cMuted
                    borderColor: root.cBorder
                    accent: root.cAccent
                    red: root.cRed
                    fgOnAccent: Theme.fgOnAccent
                    fontText: root.fontText
                    fontIcon: root.fontIcon
                    onAccepted: function(title, startDt, endDt, loc, desc, cal) {
                        const isAllDay = startDt.indexOf(" ") === -1
                        if (root.editingEvent !== null) {
                            engine.deleteEvent(root.editingEvent.id, root.editingEvent.title)
                            Qt.callLater(function() {
                                engine.createEvent(title, startDt, endDt, isAllDay, loc, cal)
                            })
                            root.editingEvent = null
                        } else {
                            engine.createEvent(title, startDt, endDt, isAllDay, loc, cal)
                        }
                        root.showEditor = false
                    }
                    onCancelled: root.showEditor = false
                }
            }
        }
    }
}
