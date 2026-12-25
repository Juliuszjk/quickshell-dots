pragma ComponentBehavior: Bound

import QtQuick
import "../../services" as Svc
import "../../theme.js" as Theme
import "../spotlight/components/timers"

// StepView — the small popup when a sequence moves on (round-3 mockup A): a
// ring split into the sequence's steps (done ones dimmed, the new one just
// started), "<name> · 5:00 started", which step it is and what comes next, and
// a line running out over the time the popup stays (`remain`, 1 → 0).

Item {
    id: root

    property var  timer: null   // a snapshot taken when the step started
    property real remain: 1

    readonly property var steps: timer ? timer.steps : []
    readonly property int step:  timer ? timer.step : 0

    Row {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -4
        spacing: 16

        // ── STEP RING ─────────────────────────────────────────────────────────
        TimerRing {
            anchors.verticalCenter: parent.verticalCenter
            size:      56
            thickness: 5
            steps:     root.steps
            step:      root.step
            frac:      Svc.Timers.progress(root.timer)

            Text {
                anchors.centerIn: parent
                text:           "\u{F051F}"
                font.family:    Theme.iconFont
                font.pixelSize: 17
                color:          Theme.accentBlue
            }
        }

        // ── TEXT ──────────────────────────────────────────────────────────────
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                text: root.timer
                      ? `${root.timer.name !== "" ? root.timer.name : "Timer"} · ${Svc.Timers.fmt(root.timer.total)} started` : ""
                font.family:    Theme.textFont
                font.pixelSize: 17
                font.weight:    650
                color:          Theme.fgMain
            }
            Text {
                text: !root.timer ? ""
                      : `Step ${root.step + 1} of ${root.steps.length}`
                        + (root.step + 1 < root.steps.length ? ` · next ${Svc.Timers.fmt(root.steps[root.step + 1])}` : " · last step")
                font.family:    Theme.textFont
                font.pixelSize: 13
                color:          Theme.fgMuted
            }
        }
    }

    // ── AUTO-HIDE LINE ────────────────────────────────────────────────────────
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 24; bottomMargin: 10 }
        height: 3
        radius: 2
        color:  Theme.subtleFillHover

        Rectangle {
            width:  parent.width * Math.max(0, Math.min(1, root.remain))
            height: parent.height
            radius: 2
            color:  Theme.accent
        }
    }
}
