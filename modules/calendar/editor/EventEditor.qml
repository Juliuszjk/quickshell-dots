import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components/controls" as Controls

Rectangle {
    id: root

    readonly property int defaultDurationMin: 60

    property string prefillDate: ""
    property var availableCalendars: []

    property color bg: "#1e1e2e"
    property color bgAlt: "#313244"
    property color fg: "#cdd6f4"
    property color muted: "#a6adc8"
    property color borderColor: "#45475a"
    property color accent: "#89b4fa"
    property color red: "#f38ba8"
    property color fgOnAccent: "#11111b"
    property string fontText: "Inter"
    property string fontIcon: "JetBrainsMono Nerd Font"

    signal accepted(string title, string startDt, string endDt,
                    string location, string desc, string calendar)
    signal cancelled()

    color: root.bg
    radius: 14
    clip: true
    border.width: 1
    border.color: root.borderColor

    property string _title:    ""
    property string _date:     ""
    property string _timeFrom: ""
    property string _timeTo:   ""
    property string _location: ""
    property string _desc:     ""
    property string _calendar: ""
    property bool   _allDay:   false

    function reset(date) {
        _title    = ""
        _date     = date || prefillDate || _todayStr()
        _timeFrom = "09:00"
        _timeTo   = "10:00"
        _location = ""
        _desc     = ""
        _calendar = availableCalendars.length > 0 ? availableCalendars[0] : ""
        _allDay   = false
        titleField.forceActiveFocus()
    }

    function resetForEdit(evt) {
        _title    = evt.title || ""
        _date     = evt.startDate || _todayStr()
        _timeFrom = evt.startTime || "09:00"
        _timeTo   = evt.endTime || "10:00"
        _location = evt.location || ""
        _desc     = evt.description || ""
        _calendar = evt.calendar || (availableCalendars.length > 0 ? availableCalendars[0] : "")
        _allDay   = evt.allDay || false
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
        const startDt = _allDay ? _date : _date + " " + _timeFrom
        const endDt   = _allDay ? _date : _date + " " + _timeTo
        root.accepted(_title.trim(), startDt, endDt, _location.trim(), _desc.trim(), _calendar)
    }

    ColumnLayout {
        anchors { fill: parent; margins: 16 }
        spacing: 12

        Controls.EditorField {
            id: titleField
            Layout.fillWidth: true
            placeholder: "Event title"
            text: root._title
            fg: root.fg; accent: root.accent; borderColor: root.borderColor
            fontText: root.fontText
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
                fg: root.fg; accent: root.accent; borderColor: root.borderColor
                fontText: root.fontText
                onFieldTextChanged: function(t) { root._date = t }
                onFieldAccepted: _allDay ? titleField.forceActiveFocus() : fromField.forceActiveFocus()
            }
            Rectangle {
                width: 64; height: 32; radius: 8
                color: root._allDay
                       ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.2)
                       : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06)
                border.width: 1
                border.color: root._allDay
                              ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.5)
                              : root.borderColor
                Behavior on color { ColorAnimation { duration: 120 } }
                Label {
                    anchors.centerIn: parent
                    text: "All day"
                    font.family: root.fontText
                    font.pixelSize: 11
                    font.weight: 700
                    color: root._allDay ? root.accent : root.muted
                }
                MouseArea { anchors.fill: parent; onClicked: root._allDay = !root._allDay }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: !root._allDay

            Controls.EditorField {
                id: fromField
                Layout.fillWidth: true
                placeholder: "From (HH:MM)"
                text: root._timeFrom
                fg: root.fg; accent: root.accent; borderColor: root.borderColor
                fontText: root.fontText
                onFieldTextChanged: function(t) { root._timeFrom = t }
                onFieldAccepted: toField.forceActiveFocus()
            }
            Label {
                text: "→"
                font.family: root.fontText
                font.pixelSize: 14
                color: root.muted
            }
            Controls.EditorField {
                id: toField
                Layout.fillWidth: true
                placeholder: "To (HH:MM)"
                text: root._timeTo
                fg: root.fg; accent: root.accent; borderColor: root.borderColor
                fontText: root.fontText
                onFieldTextChanged: function(t) { root._timeTo = t }
                onFieldAccepted: locationField.forceActiveFocus()
            }
        }

        Controls.EditorField {
            id: locationField
            Layout.fillWidth: true
            placeholder: "Location (optional)"
            text: root._location
            fg: root.fg; accent: root.accent; borderColor: root.borderColor
            fontText: root.fontText
            onFieldTextChanged: function(t) { root._location = t }
            onFieldAccepted: root._submit()
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: root.availableCalendars.length > 1

            Label {
                text: "Calendar"
                font.family: root.fontText
                font.pixelSize: 12
                color: root.muted
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: root.availableCalendars
                    delegate: Rectangle {
                        property bool active: root._calendar === modelData
                        height: 26
                        width: calLbl.implicitWidth + 16
                        radius: 6
                        color: active
                               ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.2)
                               : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06)
                        border.width: 1
                        border.color: active
                                      ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.5)
                                      : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }
                        Label {
                            id: calLbl
                            anchors.centerIn: parent
                            text: modelData
                            font.family: root.fontText
                            font.pixelSize: 12
                            font.weight: active ? 700 : 400
                            color: active ? root.accent : root.muted
                        }
                        MouseArea { anchors.fill: parent; onClicked: root._calendar = modelData }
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
                       ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.08)
                       : "transparent"
                border.width: 1; border.color: root.borderColor
                Label {
                    anchors.centerIn: parent
                    text: "Cancel"
                    font.family: root.fontText
                    font.pixelSize: 14
                    color: root.fg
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
                       ? (saveMa.containsMouse ? Qt.darker(root.accent, 1.1) : root.accent)
                       : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.3)
                Behavior on color { ColorAnimation { duration: 120 } }
                Label {
                    anchors.centerIn: parent
                    text: "Save"
                    font.family: root.fontText
                    font.pixelSize: 14
                    font.weight: 800
                    color: root.fgOnAccent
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
