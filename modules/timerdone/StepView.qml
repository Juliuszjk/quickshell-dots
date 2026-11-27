pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import "../../services" as Svc
import "../../theme.js" as Theme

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
        Item {
            id: ring
            readonly property real size:   56
            readonly property real stroke: 5
            readonly property real r:      size / 2 - stroke / 2
            readonly property real circ:   2 * Math.PI * r
            readonly property real gap:    Math.min(10, circ * 0.02)
            readonly property real total:  root.steps.reduce((a, b) => a + b, 0)
            // Per step: start angle and sweep (degrees), the gap left after it
            readonly property var segs: {
                const out = []
                let at = 0
                for (const s of root.steps) {
                    const len = s / total * circ
                    out.push({ start: -90 + at / circ * 360, sweep: Math.max(0.1, len - gap) / circ * 360 })
                    at += len
                }
                return out
            }

            anchors.verticalCenter: parent.verticalCenter
            width:  size
            height: size

            Repeater {
                model: ring.segs

                Shape {
                    id: seg
                    required property var modelData
                    required property int index
                    // Done steps full and dimmed; the new one only as far as it got
                    readonly property real fillTo: seg.index < root.step ? 1
                        : seg.index === root.step ? Math.max(0.01, Svc.Timers.progress(root.timer)) : 0

                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        fillColor:   "transparent"
                        strokeColor: Qt.alpha(Theme.fgMain, 0.12)
                        strokeWidth: ring.stroke
                        capStyle:    ShapePath.RoundCap
                        PathAngleArc {
                            centerX: ring.size / 2; centerY: ring.size / 2
                            radiusX: ring.r;        radiusY: ring.r
                            startAngle: seg.modelData.start
                            sweepAngle: seg.modelData.sweep
                        }
                    }
                    ShapePath {
                        fillColor:   "transparent"
                        strokeColor: seg.fillTo <= 0 ? "transparent"
                                   : seg.index < root.step ? Qt.alpha(Theme.accent, 0.45) : Theme.accent
                        strokeWidth: ring.stroke
                        capStyle:    ShapePath.RoundCap
                        PathAngleArc {
                            centerX: ring.size / 2; centerY: ring.size / 2
                            radiusX: ring.r;        radiusY: ring.r
                            startAngle: seg.modelData.start
                            sweepAngle: seg.modelData.sweep * seg.fillTo
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                text:           "\u{F051F}"
                font.family:    Theme.iconFont
                font.pixelSize: Math.round(ring.size * 0.3)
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
