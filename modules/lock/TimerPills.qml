import QtQuick
import "../../theme.js" as Theme
import "../../services" as Svc
import "../../components" as Lib

// TimerPills — the lock screen's row of running / done timers and the
// stopwatch, under the date: a small ring, digits and name per pill. A done
// timer gets "+1 min" and "Dismiss", so its alarm can be stopped without
// unlocking; a running one pauses / resumes. A ringing or snoozed alarm gets
// Snooze / Stop. Follows the service's 1 Hz tick.

Row {
    id: root

    // Any button press, so the lock surface can give the password field its focus back
    signal interacted()

    spacing: 10

    component PillButton: Rectangle {
        id: pb
        property string icon:  ""
        property string label: ""
        property bool   filled: false
        signal clicked()
        anchors.verticalCenter: parent.verticalCenter
        width:  label !== "" ? labelText.implicitWidth + 24 : 30
        height: 30
        radius: 15
        color:  filled ? (pbMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent)
              : pbMouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            visible:        pb.label === ""
            anchors.centerIn: parent
            text:           pb.icon
            font.family:    Theme.iconFont
            font.pixelSize: 15
            color:          pb.filled ? Theme.fgOnAccent : Theme.fgMain
        }
        Text {
            id: labelText
            visible:        pb.label !== ""
            anchors.centerIn: parent
            text:           pb.label
            font.family:    Theme.textFont
            font.pixelSize: 13
            font.weight:    700
            color:          pb.filled ? Theme.fgOnAccent : Theme.fgMain
        }
        MouseArea {
            id: pbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    { pb.clicked(); root.interacted() }
        }
    }

    component Pill: Rectangle {
        id: pill
        property real   value:  0          // ring fill, 0..1
        property color  tint:   Theme.accent
        property string glyph:  ""
        property string digits: ""
        property string name:   ""
        property bool   dim:    false
        default property alias buttons: btnRow.data

        height: 44
        width:  content.implicitWidth + 14 + 8
        radius: 22
        color:  Qt.alpha(Theme.bgCard, 0.55)
        border.width: 1
        border.color: Theme.border

        Row {
            id: content
            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 10

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: 30; height: 30
                Lib.CircularProgress {
                    anchors.fill: parent
                    thickness: 3
                    gapAngle:  12
                    value:     pill.value
                    fgColour:  pill.tint
                    bgColour:  Qt.alpha(pill.tint, 0.18)
                }
                Text {
                    anchors.centerIn: parent
                    text:           pill.glyph
                    font.family:    Theme.iconFont
                    font.pixelSize: 13
                    color:          pill.tint
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text:           pill.digits
                font.family:    Theme.textFont
                font.pixelSize: 17
                font.weight:    800
                font.features:  { "tnum": 1 }
                color:          pill.dim ? Theme.fgMuted : Theme.fgMain
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible:        pill.name !== ""
                text:           pill.name
                width:          Math.min(implicitWidth, 160)
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 14
                color:          Theme.fgMuted
            }
            Row {
                id: btnRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
            }
        }
    }

    // ── TIMERS ────────────────────────────────────────────────────────────────
    Repeater {
        model: Svc.Timers.timers
        delegate: Pill {
            id: tp
            required property var modelData
            readonly property var  t:      modelData
            readonly property real leftMs: t.done ? 0 : t.paused ? t.left : Math.max(0, t.endsAt - Svc.Timers.now)
            readonly property bool last:   !t.paused && !t.done && leftMs <= 10000

            value:  t.done ? 1 : leftMs / Math.max(1, t.total * 1000)
            tint:   t.done ? Theme.accent : t.paused ? Theme.fgMuted : last ? Theme.accentRed : Theme.accent
            glyph:  t.done ? "󰂞" : t.paused ? "󰏤" : "󰔟"
            digits: t.done ? "Done" : Svc.Timers.fmt(Math.ceil(leftMs / 1000))
            name:   t.name + (t.steps.length > 1 ? " " + (t.step + 1) + "/" + t.steps.length : "")
            dim:    t.paused

            PillButton {
                visible:   !tp.t.done
                icon:      tp.t.paused ? "󰐊" : "󰏤"
                onClicked: Svc.Timers.toggle(tp.t.id)
            }
            PillButton {
                visible:   tp.t.done
                label:     "+1 min"
                onClicked: Svc.Timers.addTime(tp.t.id, 60)
            }
            PillButton {
                visible:   tp.t.done
                label:     "Dismiss"
                filled:    true
                onClicked: Svc.Timers.dismiss(tp.t.id)
            }
        }
    }

    // ── ALARMS ────────────────────────────────────────────────────────────────
    Repeater {
        model: Svc.Timers.alarms.filter(a => a.firing || a.snoozeUntil > 0)
        delegate: Pill {
            id: ap
            required property var modelData
            readonly property var a: modelData

            value:  1
            tint:   a.firing ? Theme.accent : Theme.fgMuted
            glyph:  a.firing ? "󰂞" : "󰒲"
            digits: a.firing ? Svc.Timers.fmtClock(a.hour, a.minute) : Qt.formatTime(new Date(a.snoozeUntil), "HH:mm")
            name:   a.firing ? a.name : "Snoozed"
            dim:    !a.firing

            PillButton {
                visible:   ap.a.firing
                label:     "Snooze"
                onClicked: Svc.Timers.snoozeAlarm(ap.a.id, 5)
            }
            PillButton {
                label:     "Stop"
                filled:    true
                onClicked: Svc.Timers.stopAlarm(ap.a.id)
            }
        }
    }

    // ── STOPWATCH ─────────────────────────────────────────────────────────────
    Pill {
        id: swp
        readonly property var sw: Svc.Timers.stopwatch
        visible: sw.active
        value:   Math.floor(sw.elapsedMs / 1000) % 60 / 60
        tint:    sw.running ? Theme.accent : Theme.fgMuted
        glyph:   "󰔛"
        digits:  Svc.Timers.fmt(Math.floor(sw.elapsedMs / 1000))
        dim:     !sw.running

        PillButton {
            icon:      swp.sw.running ? "󰏤" : "󰐊"
            onClicked: Svc.Timers.stopwatchToggle()
        }
    }
}
