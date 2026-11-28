import QtQuick
import QtQuick.Shapes
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../media" as Media

// TimerPage — one page of the TimerPager: a timer (ring with the time left,
// name, pause/resume, +1 min, cancel or dismiss) or the stopwatch (60-tick
// dial, digits, start/pause, lap, reset). Kept apart from the pager so its look
// can change on its own. Fills its pager slot: controls at the bottom, the
// ring (as wide as the page allows) and its label centred in the space above.

Item {
    id: page

    property var  timer: null    // a Svc.Timers object; ignored when isSw
    property bool isSw:  false
    property real now:   0       // wall ms, from the pager (frozen while hidden)

    readonly property int gap: 6   // ring → label

    implicitWidth:  loader.implicitWidth
    implicitHeight: loader.implicitHeight

    Loader {
        id: loader
        anchors.fill: parent
        sourceComponent:  page.isSw ? swPage : timerPage
    }

    // ── TIMER PAGE ────────────────────────────────────────────────────────────
    Component {
        id: timerPage
        Item {
            id: tp
            readonly property var  t:       page.timer
            readonly property real leftMs:  !t || t.done ? 0 : t.paused ? t.left : Math.max(0, t.endsAt - page.now)
            readonly property bool last:    !!t && !t.paused && !t.done && leftMs <= 10000
            readonly property color tint:   !t ? Theme.fgMuted : t.done ? Theme.accent : t.paused ? Theme.fgMuted
                                          : last ? Theme.accentRed : Theme.accent
            readonly property real dial: Math.max(0, Math.min(width, tpBtns.y - Theme.gapCard - tpLabel.height - page.gap))

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y:       (tpBtns.y - Theme.gapCard - height) / 2
                spacing: page.gap

                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: tp.dial; height: tp.dial
                    Lib.CircularProgress {
                        anchors.fill: parent
                        thickness: 4
                        gapAngle:  10
                        value:     !tp.t || tp.t.done ? 1 : tp.leftMs / Math.max(1, tp.t.total * 1000)
                        fgColour:  tp.tint
                        bgColour:  Qt.alpha(tp.tint, 0.18)
                    }
                    Text {
                        anchors.centerIn: parent
                        visible:        !!tp.t && tp.t.done
                        text:           "󰂞"
                        font.family:    Theme.iconFont
                        font.pixelSize: Math.round(tp.dial * 0.3)
                        color:          Theme.accent
                    }
                    Text {
                        anchors.centerIn: parent
                        visible:        !!tp.t && !tp.t.done
                        text:           Svc.Timers.fmt(Math.ceil(tp.leftMs / 1000))
                        font.family:    Theme.textFont
                        font.pixelSize: Math.round(tp.dial * (text.length > 5 ? 0.17 : 0.22))
                        font.weight:    700
                        font.features:  { "tnum": 1 }
                        color:          tp.t && tp.t.paused ? Theme.fgMuted : Theme.fgMain
                    }
                }
                Text {
                    id: tpLabel
                    anchors.horizontalCenter: parent.horizontalCenter
                    width:               tp.width
                    horizontalAlignment: Text.AlignHCenter
                    elide:               Text.ElideRight
                    text: !tp.t ? "" : tp.t.done ? "Done" + (tp.t.name ? " · " + tp.t.name : "")
                        : (tp.t.name || "Timer") + (tp.t.steps.length > 1 ? " " + (tp.t.step + 1) + "/" + tp.t.steps.length : "")
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                    color:          tp.t && tp.t.done ? Theme.accent : Theme.fgMuted
                }
            }
            Row {
                id: tpBtns
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                spacing: 4
                Media.RoundButton {
                    visible:  !!tp.t && !tp.t.done
                    size: 26; iconSize: 14
                    icon:     tp.t && tp.t.paused ? "󰐊" : "󰏤"
                    onClicked: Svc.Timers.toggle(tp.t.id)
                }
                Media.RoundButton {
                    size: 26; iconSize: 14
                    icon:      "󱫢"
                    onClicked: Svc.Timers.addTime(tp.t.id, 60)
                }
                Media.RoundButton {
                    size: 26; iconSize: 14
                    filled:    !!tp.t && tp.t.done
                    icon:      tp.t && tp.t.done ? "󰄬" : "󰅖"
                    onClicked: tp.t.done ? Svc.Timers.dismiss(tp.t.id) : Svc.Timers.cancel(tp.t.id)
                }
            }
        }
    }

    // ── STOPWATCH PAGE ────────────────────────────────────────────────────────
    Component {
        id: swPage
        Item {
            id: sp
            readonly property var  sw:     Svc.Timers.stopwatch
            readonly property real elapsed: sw.baseMs + (sw.running ? Math.max(0, page.now - sw.startedAt) : 0)
            readonly property color tint:  sw.running ? Theme.accent : Theme.fgMuted
            readonly property real dial: Math.max(0, Math.min(width, spBtns.y - Theme.gapCard - spLabel.height - page.gap))

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y:       (spBtns.y - Theme.gapCard - height) / 2
                spacing: page.gap

                // 60-tick dial; the arc sweeps the current minute, a tick per second
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: sp.dial; height: sp.dial
                    Repeater {
                        model: 60
                        delegate: Rectangle {
                            required property int index
                            readonly property bool major: index % 5 === 0
                            x: sp.dial / 2 - width / 2; y: 0
                            width:  major ? 1.5 : 1
                            height: major ? 5 : 3
                            color:  Qt.alpha(Theme.fgMain, major ? 0.5 : 0.22)
                            transform: Rotation { origin.x: width / 2; origin.y: sp.dial / 2; angle: index * 6 }
                        }
                    }
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            fillColor:   "transparent"
                            strokeColor: sp.tint
                            strokeWidth: 2.5
                            capStyle:    ShapePath.RoundCap
                            PathAngleArc {
                                centerX: sp.dial / 2; centerY: sp.dial / 2
                                radiusX: sp.dial * 0.375; radiusY: sp.dial * 0.375
                                startAngle: -90
                                sweepAngle: Math.max(0.01, Math.floor(sp.elapsed / 1000) % 60 * 6)
                            }
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        text:           Svc.Timers.fmt(Math.floor(sp.elapsed / 1000))
                        font.family:    Theme.textFont
                        font.pixelSize: Math.round(sp.dial * (text.length > 5 ? 0.17 : 0.22))
                        font.weight:    700
                        font.features:  { "tnum": 1 }
                        color:          sp.sw.running ? Theme.fgMain : Theme.fgMuted
                    }
                }
                Text {
                    id: spLabel
                    anchors.horizontalCenter: parent.horizontalCenter
                    width:               sp.width
                    horizontalAlignment: Text.AlignHCenter
                    elide:               Text.ElideRight
                    text:           sp.sw.laps.length ? "Lap " + (sp.sw.laps.length + 1) : "Stopwatch"
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                    color:          Theme.fgMuted
                }
            }
            Row {
                id: spBtns
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                spacing: 4
                Media.RoundButton {
                    size: 26; iconSize: 14
                    filled:    !sp.sw.running
                    icon:      sp.sw.running ? "󰏤" : "󰐊"
                    onClicked: Svc.Timers.stopwatchToggle()
                }
                Media.RoundButton {
                    size: 26; iconSize: 14
                    enabled:   sp.sw.running
                    opacity:   enabled ? 1 : 0.4
                    icon:      "󰈻"
                    onClicked: Svc.Timers.stopwatchLap()
                }
                Media.RoundButton {
                    size: 26; iconSize: 14
                    icon:      "󰑙"
                    onClicked: Svc.Timers.stopwatchReset()
                }
            }
        }
    }
}
