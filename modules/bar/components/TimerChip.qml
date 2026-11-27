import QtQuick
import QtQuick.Shapes
import "../../../theme.js" as Theme
import "../../../services" as Svc

// TimerChip — one countdown or the stopwatch in the bar's title tab (TitleCenter):
// a 22 px ring like the playing track's, the digits and, for a countdown, its
// name. The ring is the time left of the current step (stopwatch: the seconds of
// the running minute, on a 12-tick dial). The last 10 s turn red and the ring
// pulses once a second; a finished timer counts the time since and its tab
// flashes once a second for 10 s, then stays tinted (`tint`, drawn by the tab's
// owner) until dismissed. Everything else changes once a second at most.

Item {
    id: root

    property string kind:  "timer"   // "timer" | "stopwatch"
    property var    timer: null      // Svc.Timers object (kind "timer")
    property int    more:  0         // further timers not shown ("+N")
    property color  textColor: Theme.fgMain

    readonly property var  svc:    Svc.Timers
    readonly property bool isSw:   kind === "stopwatch"
    readonly property bool done:   !isSw && !!timer && timer.done
    readonly property bool paused: isSw ? !svc.stopwatch.running : !!timer && timer.paused
    readonly property int  secs:   isSw ? Math.floor(svc.stopwatch.elapsedMs / 1000) : svc.remaining(timer)
    readonly property bool last10: !isSw && !!timer && !timer.paused && !timer.done && secs <= 10
    // The bar reveals its centre for these in focus mode
    readonly property bool urgent: last10 || done

    // ── DONE: FLASH, THEN TINT ────────────────────────────────────────────────
    // `clock` ticks only while done: 2 Hz while flashing (the flash's phase), 1 Hz
    // after (the time since)
    property real clock:   Date.now()
    readonly property real overMs:   done ? Math.max(0, clock - timer.doneAt) : 0
    readonly property bool flashing: done && overMs < 10000
    property bool flashOn: false
    readonly property color tint: !done ? "transparent"
                                : flashing ? (flashOn ? Qt.alpha(Theme.accent, 0.45) : Qt.alpha(Theme.accent, 0))
                                : Qt.alpha(Theme.accent, 0.27)
    Timer {
        interval: root.flashing ? 500 : 1000
        repeat:   true
        running:  root.done && !Svc.LockState.locked
        triggeredOnStart: true
        onTriggered: {
            root.clock   = Date.now()
            root.flashOn = root.flashing && !root.flashOn
        }
        onRunningChanged: if (!running) root.flashOn = false
    }

    readonly property color stateColor: last10 ? Theme.accentRed : paused ? Theme.fgMuted : Theme.accent
    readonly property real  ringValue: isSw ? (secs % 60) / 60
                                     : done ? 1
                                     : timer && timer.total > 0 ? Math.min(1, secs / timer.total) : 0

    implicitWidth:  row.implicitWidth
    implicitHeight: 22

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        // ── RING ──────────────────────────────────────────────────────────────
        Item {
            id: ring
            width: 22; height: 22
            anchors.verticalCenter: parent.verticalCenter

            // The last 10 s: a tick once a second (300 ms, then still)
            NumberAnimation on scale {
                id: pulse
                running: false
                from: 1.22; to: 1
                duration: 300
                easing.type: Easing.OutCubic
            }
            Connections {
                target: root
                function onSecsChanged() { if (root.last10 && !Svc.LockState.locked) pulse.restart() }
            }

            // Stopwatch: a 12-tick dial instead of the track
            Repeater {
                model: root.isSw ? 12 : 0
                Rectangle {
                    required property int index
                    x: 11 - width / 2; y: 0
                    width: 1.5; height: 2.5
                    radius: 0.75
                    color: Qt.alpha(Theme.fgMain, 0.3)
                    transform: Rotation { origin.x: 0.75; origin.y: 11; angle: index * 30 }
                }
            }

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor:   "transparent"
                    strokeColor: root.isSw ? "transparent" : Qt.alpha(Theme.fgMain, 0.15)
                    strokeWidth: 2
                    PathAngleArc { centerX: 11; centerY: 11; radiusX: 10; radiusY: 10; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    fillColor:   "transparent"
                    strokeColor: root.stateColor
                    strokeWidth: 2
                    capStyle:    ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 11; centerY: 11; radiusX: 10; radiusY: 10
                        startAngle: -90
                        sweepAngle: 360 * Math.max(0.005, root.ringValue)
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                text:           root.done ? "󰂞" : root.paused ? "󰏤" : root.isSw ? "󰔛" : "󰔟"
                font.family:    Theme.iconFont
                font.pixelSize: 11
                color:          root.stateColor
            }
        }

        // ── DIGITS AND NAME ───────────────────────────────────────────────────
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           root.done ? "Time's up" : root.svc.fmt(root.secs)
            font.family:    Theme.textFont
            font.weight:    Font.DemiBold
            font.pixelSize: 15
            font.features:  { "tnum": 1 }
            color:          root.last10 ? Theme.accentRed : root.paused ? Theme.fgMuted : root.textColor
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible:        text !== ""
            text: {
                if (root.isSw || !root.timer) return ""
                const t = root.timer
                if (t.done) return "+" + root.svc.fmt(Math.floor(root.overMs / 1000))
                const name = t.name || (t.paused ? "Paused" : "Timer")
                return t.steps.length > 1 ? name + " " + (t.step + 1) + "/" + t.steps.length : name
            }
            elide:          Text.ElideRight
            width:          Math.min(implicitWidth, 200)
            font.family:    Theme.textFont
            font.weight:    Font.Medium
            font.pixelSize: 13
            font.features:  { "tnum": 1 }
            color:          Theme.fgMuted
        }

        // Several timers: the others as a count
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.more > 0
            width:   moreText.implicitWidth + 12
            height:  18
            radius:  9
            color:   Qt.alpha(Theme.fgMain, 0.1)

            Text {
                id: moreText
                anchors.centerIn: parent
                text:           "+" + root.more
                font.family:    Theme.textFont
                font.weight:    Font.DemiBold
                font.pixelSize: 11
                color:          Theme.fgMuted
            }
        }
    }
}
