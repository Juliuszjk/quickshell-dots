import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components/controls" as Controls
import "../../../theme.js" as Theme
import "../../../utils"

// EventEditor — create or edit an event: title, date, time range or all day,
// location, description, calendar. Emits accepted(...) / cancelled().

Rectangle {
    id: root

    property string prefillDate: ""
    // [{ id, name }]; the chips show names, accepted() gives the id
    property var availableCalendars: []

    signal accepted(string title, string startDt, string endDt,
                    string location, string desc, string calendar)
    signal cancelled()

    color: Theme.bgCard
    radius: 14
    clip: true
    border.width: 1
    border.color: Theme.border

    property string _title:    ""
    property string _date:     ""
    property string _timeFrom: ""
    property string _timeTo:   ""
    property string _location: ""
    property string _desc:     ""
    property string _calendar: ""
    property bool   _allDay:   false
    property bool   _pickerOpen: false
    // Days from the start date to the end date of an all-day event (its end
    // date field). A timed event shows one date: an edit keeps its span (from
    // `_timedSpan`, the edited event's) unless the times change on a span under
    // 2 days, which then follows the times. Moving the start date keeps the length.
    property int    _spanDays: 0
    property int    _timedSpan: 0
    property string _loadedTimes: ""
    readonly property bool   _dateOk:  /^\d{4}-\d{2}-\d{2}$/.test(_date)
    readonly property string _endDate: _dateOk ? Dates.moveDate(_date, _spanDays).dateStr : ""
    property bool   _pickingEnd: false   // the picker serves the end date field

    function _daysBetween(a, b) {
        return Math.round((Dates.parseDateStr(b) - Dates.parseDateStr(a)) / 86400000)
    }

    function reset(date) {
        _title    = ""
        _date     = date || prefillDate || _todayStr()
        _timeFrom = "09:00"
        _timeTo   = "10:00"
        _location = ""
        _desc     = ""
        _calendar = availableCalendars.length > 0 ? availableCalendars[0].id : ""
        _allDay   = false
        _pickerOpen = false
        _spanDays = 0
        _timedSpan = 0
        _loadedTimes = _timeFrom + _timeTo
        titleField.forceActiveFocus()
    }

    function resetForEdit(evt) {
        _title    = evt.title || ""
        _date     = evt.startDate || _todayStr()
        _timeFrom = evt.startTime || "09:00"
        _timeTo   = evt.endTime || "10:00"
        _location = evt.location || ""
        _desc     = evt.description || ""
        _calendar = evt.calendarId || (availableCalendars.length > 0 ? availableCalendars[0].id : "")
        _allDay   = evt.allDay || false
        _pickerOpen = false
        _spanDays = evt.startDate && evt.endDate ? Math.max(0, _daysBetween(evt.startDate, evt.endDate)) : 0
        _timedSpan = _allDay ? 0 : _spanDays
        _loadedTimes = _timeFrom + _timeTo
        titleField.forceActiveFocus()
    }

    function _todayStr() {
        const d = new Date()
        return d.getFullYear() + "-"
             + String(d.getMonth() + 1).padStart(2, "0") + "-"
             + String(d.getDate()).padStart(2, "0")
    }

    function _submit() {
        if (!_title.trim()) return
        // A timed end before the start means the next day (22:00 → 01:00)
        let span = _spanDays
        if (!_allDay) {
            span = _timedSpan
            if (span < 2 && _timeFrom + _timeTo !== _loadedTimes)
                span = Dates.minutesOf(_timeTo) < Dates.minutesOf(_timeFrom) ? 1 : 0
        }
        const endDate = Dates.moveDate(_date, span).dateStr
        const startDt = _allDay ? _date : _date + " " + _timeFrom
        const endDt   = _allDay ? endDate : endDate + " " + _timeTo
        root.accepted(_title.trim(), startDt, endDt, _location.trim(), _desc.trim(), _calendar)
    }

    // Swallow clicks so they don't reach the timeline below
    MouseArea { anchors.fill: parent }

    ColumnLayout {
        anchors { fill: parent; margins: 16 }
        spacing: 12

        Controls.EditorField {
            id: titleField
            Layout.fillWidth: true
            placeholder: "Event title"
            text: root._title
            onFieldTextChanged: function(t) { root._title = t }
            onFieldAccepted: dateField.forceActiveFocus()
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Controls.EditorField {
                id: dateField
                Layout.fillWidth: true
                placeholder: "Date (YYYY-MM-DD)"
                text: root._date
                onFieldTextChanged: function(t) { root._date = t }
                onInputFocusedChanged: {
                    root._pickerOpen = inputFocused
                    if (inputFocused) root._pickingEnd = false
                }
                onFieldAccepted: _allDay ? endField.forceActiveFocus() : fromField.forceActiveFocus()
            }
            Rectangle {
                width: 64; height: 32; radius: 8
                color: root._allDay
                       ? Qt.alpha(Theme.accent, 0.2)
                       : Qt.alpha(Theme.fgMain, 0.06)
                border.width: 1
                border.color: root._allDay
                              ? Qt.alpha(Theme.accent, 0.5)
                              : Theme.border
                Behavior on color { ColorAnimation { duration: 120 } }
                Label {
                    anchors.centerIn: parent
                    text: "All day"
                    font.family: Theme.textFont
                    font.pixelSize: 11
                    font.weight: 700
                    color: root._allDay ? Theme.accent : Theme.fgMuted
                }
                MouseArea { anchors.fill: parent; onClicked: root._allDay = !root._allDay }
            }
        }

        // Slides open under the date field while it has focus; picking a day
        // moves on to the next field, which closes it again.
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: root._pickerOpen ? picker.implicitHeight : 0
            Layout.topMargin: root._pickerOpen ? 0 : -12
            visible: Layout.preferredHeight > 0
            clip: true
            opacity: root._pickerOpen ? 1 : 0
            Behavior on Layout.preferredHeight { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on Layout.topMargin { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }

            Controls.DatePicker {
                id: picker
                width: parent.width
                dateStr: root._pickingEnd ? root._endDate : root._date
                onPicked: function(d) {
                    if (root._pickingEnd) {
                        if (root._dateOk) root._spanDays = Math.max(0, root._daysBetween(root._date, d))
                        locationField.forceActiveFocus()
                        return
                    }
                    root._date = d
                    if (root._allDay) endField.forceActiveFocus()
                    else fromField.forceActiveFocus()
                }
            }
        }

        // Timed: From → To; all day: the end date in their place
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                visible: root._allDay
                text: "Until"
                font.family: Theme.textFont
                font.pixelSize: 14
                color: Theme.fgMuted
            }
            Controls.EditorField {
                id: endField
                visible: root._allDay
                Layout.fillWidth: true
                placeholder: "End date"
                text: root._endDate
                onFieldTextChanged: function(t) {
                    if (root._dateOk && /^\d{4}-\d{2}-\d{2}$/.test(t))
                        root._spanDays = Math.max(0, root._daysBetween(root._date, t))
                }
                onInputFocusedChanged: {
                    root._pickerOpen = inputFocused
                    if (inputFocused) root._pickingEnd = true
                    else resync()   // a typed end before the start shows the saved one
                }
                onFieldAccepted: locationField.forceActiveFocus()
            }
            Controls.EditorField {
                id: fromField
                visible: !root._allDay
                Layout.fillWidth: true
                placeholder: "From (HH:MM)"
                text: root._timeFrom
                onFieldTextChanged: function(t) { root._timeFrom = t }
                onFieldAccepted: toField.forceActiveFocus()
            }
            Label {
                visible: !root._allDay
                text: "→"
                font.family: Theme.textFont
                font.pixelSize: 14
                color: Theme.fgMuted
            }
            Controls.EditorField {
                id: toField
                visible: !root._allDay
                Layout.fillWidth: true
                placeholder: "To (HH:MM)"
                text: root._timeTo
                onFieldTextChanged: function(t) { root._timeTo = t }
                onFieldAccepted: locationField.forceActiveFocus()
            }
        }

        Controls.EditorField {
            id: locationField
            Layout.fillWidth: true
            placeholder: "Location (optional)"
            text: root._location
            onFieldTextChanged: function(t) { root._location = t }
            onFieldAccepted: root._submit()
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: root.availableCalendars.length > 1

            Label {
                text: "Calendar"
                font.family: Theme.textFont
                font.pixelSize: 12
                color: Theme.fgMuted
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: root.availableCalendars
                    delegate: Rectangle {
                        property bool active: root._calendar === modelData.id
                        height: 26
                        width: calLbl.implicitWidth + 16
                        radius: 6
                        color: active
                               ? Qt.alpha(Theme.accent, 0.2)
                               : Qt.alpha(Theme.fgMain, 0.06)
                        border.width: 1
                        border.color: active
                                      ? Qt.alpha(Theme.accent, 0.5)
                                      : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }
                        Label {
                            id: calLbl
                            anchors.centerIn: parent
                            text: modelData.name
                            font.family: Theme.textFont
                            font.pixelSize: 12
                            font.weight: active ? 700 : 400
                            color: active ? Theme.accent : Theme.fgMuted
                        }
                        MouseArea { anchors.fill: parent; onClicked: root._calendar = modelData.id }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Rectangle {
                Layout.fillWidth: true; height: 38; radius: 10
                color: cancelMa.containsMouse
                       ? Qt.alpha(Theme.fgMain, 0.08)
                       : "transparent"
                border.width: 1; border.color: Theme.border
                Label {
                    anchors.centerIn: parent
                    text: "Cancel"
                    font.family: Theme.textFont
                    font.pixelSize: 14
                    color: Theme.fgMain
                }
                MouseArea {
                    id: cancelMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.cancelled()
                }
            }
            Rectangle {
                Layout.fillWidth: true; height: 38; radius: 10
                property bool canSave: root._title.trim().length > 0 && root._date.length === 10
                color: canSave
                       ? (saveMa.containsMouse ? Qt.darker(Theme.accent, 1.1) : Theme.accent)
                       : Qt.alpha(Theme.accent, 0.3)
                Behavior on color { ColorAnimation { duration: 120 } }
                Label {
                    anchors.centerIn: parent
                    text: "Save"
                    font.family: Theme.textFont
                    font.pixelSize: 14
                    font.weight: 800
                    color: Theme.fgOnAccent
                }
                MouseArea {
                    id: saveMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: parent.canSave
                    onClicked: root._submit()
                }
            }
        }
    }
}
