pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme
import "../../services" as Svc

// DoneView — the curtain's content (round-3 mockup C): one finished timer as a
// big ring beside its name, how long it ran, the alarm counter and +1 min /
// +5 min / Dismiss; several side by side in columns, each with its own buttons,
// plus "Dismiss all". A ringing alarm takes a column the same way, with its
// time in the ring and Snooze 5 / 10 min / Stop. Fills the sheet's content area.

Item {
    id: root

    property var    timers:    []     // done timers, oldest first, then ringing alarms
    property bool   ringing:   false
    property real   beat:      0
    property string alarmText: ""
    property int    maxCols:   4

    signal addTime(int id, int sec)
    signal dismiss(int id)
    signal dismissAll()
    signal snooze(int id, int min)
    signal stop(int id)

    readonly property bool several: timers.length > 1

    function durTxt(s) {
        if (s >= 3600) return s % 3600 ? `${Math.floor(s / 3600)} h ${Math.round(s % 3600 / 60)} min` : `${s / 3600} h`
        return s >= 60 ? `${Math.round(s / 60)} min` : `${s} s`
    }
    function isAlarm(t) { return t?.kind === "alarm" }
    function ended(t) { return "ended " + Qt.locale("en_GB").toString(new Date(t.doneAt), "HH:mm") }
    // The line under the name: what ran and when it ended, or the alarm's days
    function detail(t, long) {
        if (root.isAlarm(t)) return `${Svc.Timers.daysLabel(t.days)} alarm`
        return `${root.ran(t, long)} · ${root.ended(t)}`
    }
    function digits(t) { return root.isAlarm(t) ? Svc.Timers.fmtClock(t.hour, t.minute) : "0:00" }
    readonly property string header: {
        const n = timers.length, a = timers.filter(t => root.isAlarm(t)).length
        return a === 0 ? `${n} timers done` : a === n ? `${n} alarms ringing` : `${n} alarms and timers`
    }
    // How long it ran: the step's length (added time included), a sequence's sum
    function ran(t, long) {
        if (t.steps.length > 1)
            return `${t.steps.length} steps · ${root.durTxt(t.steps.reduce((a, b) => a + b, 0))}`
        return root.durTxt(t.total) + (long ? " timer" : "")
    }
    function nameOf(t) { return t.name !== "" ? t.name : root.isAlarm(t) ? "Alarm" : "Timer" }

    // ── PIECES ────────────────────────────────────────────────────────────────
    component Label: Text {
        font.family:        Theme.textFont
        font.pixelSize:     11
        font.weight:        Font.Medium
        font.letterSpacing: 1
        font.capitalization: Font.AllUppercase
        color:              Theme.fgMuted
        opacity:            0.6
    }

    component AlarmChip: Rectangle {
        visible:        root.alarmText !== ""
        implicitWidth:  chipRow.implicitWidth + 20
        implicitHeight: chipRow.implicitHeight + 8
        radius:         12
        color:          Theme.subtleFillHover

        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 8
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text:           "\u{F057E}"
                font.family:    Theme.iconFont
                font.pixelSize: 15
                color:          Theme.accentBlue
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text:           root.alarmText
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.features:  { "tnum": 1 }
                color:          Theme.accentBlue
            }
        }
    }

    // +1 min / +5 min / Dismiss (an alarm: Snooze 5 / 10 min / Stop), the last
    // one 1.4× as wide
    component Buttons: Item {
        id: btns
        required property var timer
        property bool checkIcon: false
        readonly property bool alarm: root.isAlarm(timer)
        readonly property real unit: (width - 20) / 3.4

        implicitHeight: Theme.btnH

        PopButton {
            width: btns.unit
            text:  btns.alarm ? "Snooze 5" : "+1 min"
            onClicked: btns.alarm ? root.snooze(btns.timer.id, 5) : root.addTime(btns.timer.id, 60)
        }
        PopButton {
            x:     btns.unit + 10
            width: btns.unit
            text:  btns.alarm ? "10 min" : "+5 min"
            onClicked: btns.alarm ? root.snooze(btns.timer.id, 10) : root.addTime(btns.timer.id, 300)
        }
        PopButton {
            x:       2 * btns.unit + 20
            width:   btns.width - x
            primary: true
            icon:    btns.checkIcon ? "\u{F012C}" : ""
            text:    btns.alarm ? "Stop" : "Dismiss"
            onClicked: btns.alarm ? root.stop(btns.timer.id) : root.dismiss(btns.timer.id)
        }
    }

    component Key: Row {
        id: keyRow
        property string key:   ""
        property string label: ""
        spacing: 4
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width:        keyText.implicitWidth + 10
            height:       keyText.implicitHeight + 2
            radius:       6
            color:        Theme.bgItem
            border.width: 1
            border.color: Theme.outline
            Text {
                id: keyText
                anchors.centerIn: parent
                text:           keyRow.key
                font.family:    Theme.textFont
                font.pixelSize: 11
                color:          Theme.fgMain
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           keyRow.label
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
            opacity:        0.75
        }
    }

    // ── ONE TIMER ─────────────────────────────────────────────────────────────
    Item {
        anchors { fill: parent; leftMargin: 80; rightMargin: 80; bottomMargin: 28 }
        visible: root.timers.length === 1

        Row {
            anchors.centerIn: parent
            spacing: 64

            AlarmRing {
                anchors.verticalCenter: parent.verticalCenter
                size:      330
                stroke:    10
                digitSize: 84
                ringing:   root.ringing
                beat:      root.beat
                digits:    info.t ? root.digits(info.t) : "0:00"
            }

            ColumnLayout {
                id: info
                readonly property var t: root.timers[0] ?? null
                anchors.verticalCenter: parent.verticalCenter
                width:   470
                spacing: 14

                Label { text: root.isAlarm(info.t) ? "Alarm" : "Timer done" }
                Text {
                    Layout.fillWidth: true
                    text:           info.t ? root.nameOf(info.t) : ""
                    elide:          Text.ElideRight
                    font.family:    Theme.textFont
                    font.pixelSize: 48
                    font.weight:    650
                    color:          Theme.fgMain
                }
                Text {
                    Layout.fillWidth: true
                    text:           info.t ? root.detail(info.t, true) : ""
                    elide:          Text.ElideRight
                    font.family:    Theme.textFont
                    font.pixelSize: 17
                    color:          Theme.fgMuted
                }
                AlarmChip {}
                Item { implicitHeight: 4 }
                Buttons {
                    Layout.fillWidth: true
                    timer:     info.t
                    checkIcon: true
                    visible:   info.t !== null
                }
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    visible: !root.isAlarm(info.t)
                    spacing: 14
                    Key { key: "Enter"; label: "dismiss" }
                    Key { key: "+";     label: "1 min" }
                    Key { key: "5";     label: "+5 min" }
                    Key { key: "Esc";   label: "hide" }
                }
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.isAlarm(info.t)
                    spacing: 14
                    Key { key: "Enter"; label: "stop" }
                    Key { key: "S";     label: "snooze 5 min" }
                    Key { key: "Esc";   label: "hide" }
                }
            }
        }
    }

    // ── SEVERAL: COLUMNS ──────────────────────────────────────────────────────
    ColumnLayout {
        anchors { fill: parent; leftMargin: 64; rightMargin: 64; bottomMargin: 24 }
        visible: root.several
        spacing: 14

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: root.header
        }

        RowLayout {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            spacing: 28

            Repeater {
                model: root.several ? root.timers.slice(0, root.maxCols) : []

                Rectangle {
                    id: col
                    required property var modelData
                    Layout.fillWidth:  true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1   // equal columns
                    radius: Theme.radiusOuter
                    color:  Theme.subtleFill

                    ColumnLayout {
                        anchors { fill: parent; margins: 22 }
                        spacing: 10

                        AlarmRing {
                            Layout.alignment: Qt.AlignHCenter
                            size:      210
                            stroke:    8
                            digitSize: 52
                            ringing:   root.ringing
                            beat:      root.beat
                            digits:    root.digits(col.modelData)
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text:           root.nameOf(col.modelData)
                            elide:          Text.ElideRight
                            font.family:    Theme.textFont
                            font.pixelSize: 30
                            font.weight:    650
                            color:          Theme.fgMain
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text:           root.detail(col.modelData, false)
                            elide:          Text.ElideRight
                            font.family:    Theme.textFont
                            font.pixelSize: 15
                            color:          Theme.fgMuted
                        }
                        Item { Layout.fillHeight: true }
                        Buttons {
                            Layout.fillWidth: true
                            timer: col.modelData
                        }
                    }
                }
            }
        }

        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 16

            AlarmChip { anchors.verticalCenter: parent.verticalCenter }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width:  allText.implicitWidth + 20
                height: allText.implicitHeight + 12
                radius: 10
                color:  allMouse.containsMouse ? Theme.subtleFillHover : "transparent"
                Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutQuad } }

                Text {
                    id: allText
                    anchors.centerIn: parent
                    text:           "Dismiss all"
                    font.family:    Theme.textFont
                    font.pixelSize: 14
                    font.weight:    Font.DemiBold
                    color:          Theme.accent
                }
                MouseArea {
                    id: allMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked:    root.dismissAll()
                }
            }
        }
    }
}
