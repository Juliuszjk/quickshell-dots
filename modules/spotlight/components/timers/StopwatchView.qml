import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../../../theme.js" as Theme
import "../../../../services" as Svc
import "../../../../utils"

// StopwatchView — Spotlight's stopwatch mode (variant A · dial): a 60-tick dial
// whose arc and hand sweep once a minute, the time with centiseconds, and the
// laps beside it (newest first, fastest / slowest marked). Svc.Timers keeps the
// stopwatch; this only reads and calls it.

Item {
    id: root

    implicitHeight: col.implicitHeight

    readonly property var sw: Svc.Timers.stopwatch

    // ── CLOCK ─────────────────────────────────────────────────────────────────
    // Centiseconds and the sweep step on the shared Motion clock, only while
    // the view is shown and the stopwatch runs (or breathes, paused)
    property real nowMs: Date.now()
    readonly property bool animating: visible && sw.active
    property bool _held: false
    function _syncHold() {
        if (animating === _held) return
        _held = animating
        _held ? Motion.acquire() : Motion.release()
    }
    onAnimatingChanged: { nowMs = Date.now(); _syncHold() }
    Component.onCompleted:   _syncHold()
    Component.onDestruction: if (_held) Motion.release()
    Connections {
        target:  Motion
        enabled: root._held
        function onTick() { root.nowMs = Date.now() }
    }

    readonly property real elapsed:   sw.baseMs + (sw.running ? Math.max(0, nowMs - sw.startedAt) : 0)
    readonly property real lastTotal: sw.laps.length ? sw.laps[sw.laps.length - 1].totalMs : 0
    readonly property color tint:     sw.running || !sw.active ? Theme.accent : Theme.fgMuted

    function cs(ms) { const c = Math.floor(ms % 1000 / 10); return c < 10 ? "0" + c : String(c) }

    // ── KEYS ──────────────────────────────────────────────────────────────────
    // Sees every key of the search field first; true = handled
    function handleKey(e) {
        const ctrl = e.modifiers & Qt.ControlModifier
        switch (e.key) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:  Svc.Timers.stopwatchToggle(); return true
        case Qt.Key_Tab:
        case Qt.Key_L:      if (!ctrl) { Svc.Timers.stopwatchLap(); return true } break
        case Qt.Key_R:      if (ctrl)  { Svc.Timers.stopwatchReset(); return true } break
        case Qt.Key_Delete: Svc.Timers.stopwatchReset(); return true
        }
        return false
    }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: Theme.gapCard

        Rectangle {
            Layout.fillWidth: true
            implicitHeight:   panel.implicitHeight + 32
            color:  Theme.bgItem
            radius: Theme.radiusInner

            ColumnLayout {
                id: panel
                anchors { fill: parent; margins: 16 }
                spacing: 16

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 20

                    // ── DIAL ──────────────────────────────────────────────────
                    Item {
                        id: dial
                        implicitWidth:  208
                        implicitHeight: 208

                        readonly property real c:    104   // centre
                        readonly property real r:    100   // sweep radius
                        readonly property real frac: root.elapsed % 60000 / 60000

                        // 60 ticks, every fifth longer and brighter
                        Repeater {
                            model: 60
                            Rectangle {
                                id: tick
                                required property int index
                                readonly property bool major: index % 5 === 0
                                width:  major ? 2 : 1.5
                                height: major ? 11 : 6     // inner end at r 80 / 85, outer at 91
                                x: dial.c - width / 2
                                y: dial.c - 91
                                antialiasing: true
                                color: Qt.alpha(Theme.fgMain, major ? 0.5 : 0.22)
                                transform: Rotation { origin.x: tick.width / 2; origin.y: 91; angle: tick.index * 6 }
                            }
                        }

                        Shape {
                            anchors.fill: parent
                            visible: root.elapsed > 0
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                fillColor:   "transparent"
                                strokeColor: root.tint
                                strokeWidth: 3
                                capStyle:    ShapePath.RoundCap
                                PathAngleArc {
                                    centerX: dial.c; centerY: dial.c
                                    radiusX: dial.r; radiusY: dial.r
                                    startAngle: -90
                                    sweepAngle: 360 * Math.max(0.0001, dial.frac)
                                }
                            }
                        }

                        // The hand: a dot riding the end of the sweep
                        Rectangle {
                            readonly property real a: dial.frac * 2 * Math.PI
                            width: 10; height: 10
                            radius: 5
                            color: root.tint
                            x: dial.c + dial.r * Math.sin(a) - 5
                            y: dial.c - dial.r * Math.cos(a) - 5
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: 6

                            Row {
                                id: digitsRow
                                anchors.horizontalCenter: parent.horizontalCenter
                                // Both parts shrink together once h:mm:ss.cs gets wider
                                // than the dial's inner 160 px less a margin
                                readonly property real fit: Math.min(1, 136 / Math.max(1, mainMetrics.advanceWidth + csMetrics.advanceWidth))
                                // Paused: breathes down to 40 % every 1.6 s
                                opacity: root.sw.active && !root.sw.running
                                         ? 0.7 + 0.3 * Math.cos(2 * Math.PI * (root.nowMs % 1600) / 1600) : 1
                                Text {
                                    id: mainDigits
                                    text:           Svc.Timers.fmt(Math.floor(root.elapsed / 1000))
                                    font.family:    Theme.textFont
                                    font.pixelSize: Math.floor(40 * digitsRow.fit)
                                    font.weight:    Font.Light
                                    font.features:  { "tnum": 1 }
                                    color:          Theme.fgMain
                                    TextMetrics {
                                        id: mainMetrics
                                        text:           mainDigits.text
                                        font.family:    Theme.textFont
                                        font.pixelSize: 40
                                        font.weight:    Font.Light
                                        font.features:  { "tnum": 1 }
                                    }
                                }
                                Text {
                                    id: csDigits
                                    anchors.baseline: mainDigits.baseline
                                    text:           "." + root.cs(root.elapsed)
                                    font.family:    Theme.textFont
                                    font.pixelSize: Math.floor(20 * digitsRow.fit)
                                    font.weight:    Font.Light
                                    font.features:  { "tnum": 1 }
                                    color:          Theme.fgMuted
                                    TextMetrics {
                                        id: csMetrics
                                        text:           csDigits.text
                                        font.family:    Theme.textFont
                                        font.pixelSize: 20
                                        font.weight:    Font.Light
                                        font.features:  { "tnum": 1 }
                                    }
                                }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: !root.sw.active ? "Ready"
                                    : !root.sw.running ? "Paused"
                                    : "Lap " + (root.sw.laps.length + 1) + " · " + Svc.Timers.fmtMs(root.elapsed - root.lastTotal)
                                font.family:    Theme.textFont
                                font.pixelSize: 13
                                font.features:  { "tnum": 1 }
                                color:          Theme.fgMuted
                                opacity:        0.75
                            }
                        }
                    }

                    // ── LAPS ──────────────────────────────────────────────────
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: dial.implicitHeight

                        Text {
                            visible: root.sw.laps.length === 0
                            anchors.fill: parent
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment:   Text.AlignVCenter
                            wrapMode: Text.WordWrap
                            text: root.sw.active ? "No laps yet · Tab adds one"
                                                 : "Enter starts the stopwatch.\nLaps show up here."
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            color:          Theme.fgMuted
                            opacity:        0.6
                        }

                        ListView {
                            anchors.fill: parent
                            clip:    true
                            spacing: 2
                            boundsBehavior: Flickable.StopAtBounds
                            model: root.sw.laps.slice().reverse()

                            delegate: Rectangle {
                                id: lap
                                required property var modelData
                                required property int index
                                readonly property int  at:      root.sw.laps.length - 1 - lap.index
                                readonly property bool fastest: at === root.sw.fastest
                                readonly property bool slowest: at === root.sw.slowest

                                width:  ListView.view.width
                                height: 34
                                radius: Theme.radiusInner / 2
                                color:  lap.index % 2 === 0 ? Theme.subtleFill : "transparent"

                                Text {
                                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                                    text:           "Lap " + lap.modelData.n
                                    font.family:    Theme.textFont
                                    font.pixelSize: 13
                                    color:          Theme.fgMuted
                                }
                                Row {
                                    anchors { left: parent.left; leftMargin: 72; verticalCenter: parent.verticalCenter }
                                    spacing: 6
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text:           Svc.Timers.fmtMs(lap.modelData.lapMs)
                                        font.family:    Theme.textFont
                                        font.pixelSize: 14
                                        font.weight:    lap.fastest || lap.slowest ? Font.DemiBold : Font.Normal
                                        font.features:  { "tnum": 1 }
                                        color: lap.fastest ? Theme.accent : lap.slowest ? Theme.accentRed : Theme.fgMain
                                    }
                                    Text {
                                        visible: lap.fastest || lap.slowest
                                        anchors.verticalCenter: parent.verticalCenter
                                        text:               lap.fastest ? "FASTEST" : "SLOWEST"
                                        font.family:        Theme.textFont
                                        font.pixelSize:     10
                                        font.letterSpacing: 0.6
                                        color:   lap.fastest ? Theme.accent : Theme.accentRed
                                        opacity: 0.8
                                    }
                                }
                                Text {
                                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                    text:           Svc.Timers.fmtMs(lap.modelData.totalMs)
                                    font.family:    Theme.textFont
                                    font.pixelSize: 13
                                    font.features:  { "tnum": 1 }
                                    color:          Theme.fgMuted
                                }
                            }
                        }
                    }
                }

                // ── BUTTONS ───────────────────────────────────────────────────
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.gapCard

                    ActionButton {
                        visible: root.sw.active
                        icon: "󰦛"
                        text: "Reset"
                        onClicked: Svc.Timers.stopwatchReset()
                    }
                    ActionButton {
                        visible: root.sw.active
                        enabled: root.sw.running
                        icon: "󰈻"
                        text: "Lap"
                        onClicked: Svc.Timers.stopwatchLap()
                    }
                    ActionButton {
                        primary: true
                        icon: root.sw.running ? "󰏤" : "󰐊"
                        text: root.sw.running ? "Pause" : root.sw.active ? "Resume" : "Start"
                        onClicked: Svc.Timers.stopwatchToggle()
                    }
                }
            }
        }

        // ── KEY HINTS ─────────────────────────────────────────────────────────
        Flow {
            Layout.fillWidth:   true
            Layout.leftMargin:  4
            Layout.rightMargin: 4
            spacing: 14

            Repeater {
                model: [["Enter / Space", "start / pause"], ["Tab / L", "lap"], ["Ctrl+R", "reset"],
                        ["Esc", "hide, keeps running"]]
                delegate: KeyHint { required property var modelData; keys: modelData[0]; label: modelData[1] }
            }
        }
    }
}
