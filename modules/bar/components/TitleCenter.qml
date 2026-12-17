import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell.Hyprland
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc

// TitleCenter — middle of the bar: the playing track (any MPRIS player that is
// playing) or, otherwise, the focused window's title, in a pill (merged bar
// styles: in BarBackground's title tab, which takes `tabs`). While a track
// plays, a ring around the note shows its progress and three bars bounce next
// to it; both step (position every 500 ms, bars 8 times a second) instead of
// animating smoothly, so the bar isn't redrawn every frame for a whole song.
// Both pause under the lock screen.
//
// A countdown (Svc.Timers, the first of `timers` with "+N" for the rest) or the
// stopwatch replaces all that (TimerChip). With both, the tab splits in two,
// timer left, stopwatch right: the halves move apart with an overshoot, dip a
// little and the neck between them breaks (Bar's TabGoo draws it); when one
// ends they slide back together, fuse from the top and the leaving half is
// swallowed with a small gulp. The motion runs on `clock` only during those
// moves (and the 220 ms width changes), so a settled tab costs nothing.
// Click: Spotlight in timer / stopwatch mode, middle: pause / resume, right:
// cancel (a finished timer: dismiss; the stopwatch: reset).
// With neither, a class going on now (USOS plan) takes the title's place
// (ClassChip): the minutes left, warming to red near its end.

Item {
    id: centerGroup

    signal spotlightRequested(string mode)

    readonly property color textColor: Svc.TitleState.useAccentColor ? Theme.accent : Theme.fgMain

    height: 34

    // Whatever MPRIS player is playing right now
    property var    player:      Svc.Media.playing
    property bool   isPlaying:   player !== null
    property string trackTitle:  player ? player.trackTitle  : ""
    property string trackArtist: player ? player.trackArtist : ""

    // ── PROGRESS ──────────────────────────────────────────────────────────────
    readonly property bool showsTitle: (h0?.kind === "title") || (h1?.kind === "title")
    readonly property bool tracking: isPlaying && showsTitle && visible && !Svc.LockState.locked
    readonly property real progress: player && player.length > 0 ? Math.min(1, player.position / player.length) : 0

    property bool _polling: false
    function poll(on) {
        if (on === _polling) return
        _polling = on
        on ? Svc.Media.acquirePosition() : Svc.Media.releasePosition()
    }
    onTrackingChanged: poll(tracking)
    Component.onDestruction: poll(false)

    property var eq: [0.3, 0.3, 0.3]
    Timer {
        interval: 125
        repeat:   true
        running:  centerGroup.tracking
        onTriggered: centerGroup.eq = [Math.random(), Math.random(), Math.random()]
        onRunningChanged: if (!running) centerGroup.eq = [0.3, 0.3, 0.3]
    }

    // ── WHAT SHOWS ────────────────────────────────────────────────────────────
    readonly property var  svc:        Svc.Timers
    readonly property var  shownTimer: svc.timers.length ? svc.timers[0] : null
    readonly property var  wanted: {
        const w = []
        if (svc.hasTimers)        w.push("timer")
        if (svc.stopwatch.active) w.push("stopwatch")
        return w.length ? w : [currentClass ? "class" : "title"]
    }

    // The class going on now; `nowMs` ticks on whole minutes, when classes start
    // and end, and only while there is a plan
    property real nowMs: Date.now()
    readonly property var currentClass: {
        Svc.UsosService.classes
        return Svc.UsosService.classAt(nowMs)
    }
    Timer {
        id: minuteTick
        interval: 60000 - Date.now() % 60000 + 50
        running:  Svc.UsosService.classes.length > 0 && !Svc.LockState.locked
        onTriggered: {
            centerGroup.nowMs = Date.now()
            interval = 60000 - Date.now() % 60000 + 50
            restart()
        }
        onRunningChanged: if (running) centerGroup.nowMs = Date.now()
    }
    onWantedChanged: sync(false)

    // The halves' tabs for BarBackground (x in this item), and what the bar
    // needs to know about them
    readonly property var  halves: [h0, h1].filter(h => h && h.live)
    readonly property var  tabs:   halves.filter(h => h.bw > 0.5)
        .map(h => ({ x: h.x, w: h.bw, hf: h.bh / 40, tint: h.tint }))
    // Focus mode reveals the centre for a timer's last 10 s and a finished one
    readonly property bool urgent: halves.some(h => !h.dying && h.urgent)
    // The halves split or join: the neck between them is drawn (Bar's TabGoo)
    readonly property bool morphing: moving && clock < busy && halves.length === 2

    width: Math.max(1, 2 * Math.max(0, ...halves.map(h => Math.abs(h.cx) + h.bw / 2)))

    function act(kind, button) {
        if (kind === "timer") {
            const t = shownTimer
            if (!t) return
            if (button === Qt.LeftButton)        spotlightRequested("timer")
            else if (button === Qt.MiddleButton) { if (!t.done) svc.toggle(t.id) }
            else if (button === Qt.RightButton)  t.done ? svc.dismiss(t.id) : svc.cancel(t.id)
        } else if (kind === "stopwatch") {
            if (button === Qt.LeftButton)        spotlightRequested("stopwatch")
            else if (button === Qt.MiddleButton) svc.stopwatchToggle()
            else if (button === Qt.RightButton)  svc.stopwatchReset()
        }
    }

    // ── MOTION ────────────────────────────────────────────────────────────────
    // Port of the approved mockup's tweens: each half has tracks for its centre
    // (cx, from this item's middle), width, height (40 = full) and content
    // opacity; a track eases from where it is to a target, optionally after a
    // delay and with a sine `bump` on top (the dip and the gulp). `clock` (ms)
    // advances only while a track is moving.
    property real clock: 0
    property real busy:  0    // the split / join runs until then: no new one starts
    property bool moving: false   // clockAnim runs (also across its restarts)
    NumberAnimation {
        id: clockAnim
        target: centerGroup; property: "clock"
        easing.type: Easing.Linear
        onFinished: centerGroup.settle()
    }
    function runUntil(t) {
        if (clockAnim.running && clockAnim.to >= t) return
        clockAnim.stop()
        clockAnim.from     = clock
        clockAnim.to       = t
        clockAnim.duration = Math.max(1, t - clock)
        moving = true
        clockAnim.start()
    }

    function ease(name, e) {
        if (name === "linear")     return e
        if (name === "inCubic")    return e * e * e
        if (name === "inOutCubic") return e < 0.5 ? 4 * e * e * e : 1 - Math.pow(-2 * e + 2, 3) / 2
        if (name.startsWith("outBack:")) {
            const s = Number(name.slice(8)), c3 = s + 1
            return 1 + c3 * Math.pow(e - 1, 3) + s * Math.pow(e - 1, 2)
        }
        return 1 - Math.pow(1 - e, 3)   // outCubic
    }
    function track(v) { return { from: v, to: v, t0: 0, dur: 0, ease: "linear", bump: 0 } }
    function val(p, clk) {
        if (clk <= p.t0) return p.from
        const e = p.dur > 0 ? Math.min(1, (clk - p.t0) / p.dur) : 1
        return p.from + (p.to - p.from) * ease(p.ease, e) + p.bump * Math.sin(Math.PI * e)
    }
    function go(h, key, to, dur, easing, delay, bump) {
        const tr = Object.assign({}, h.tr), d = delay || 0
        tr[key] = { from: val(tr[key], clock), to: to, t0: clock + d, dur: dur,
                    ease: easing || "outCubic", bump: bump || 0 }
        h.tr = tr
        runUntil(clock + d + dur)
    }
    function snap(h, key, v) {
        const tr = Object.assign({}, h.tr)
        tr[key] = track(v)
        h.tr = tr
    }

    // Targets for the live halves: one centred, or timer left + stopwatch right
    readonly property real gap: Svc.BarStyle.merged ? 72 : 26
    function targets() {
        const live = halves.filter(h => !h.dying), out = new Map()
        if (live.length === 1) out.set(live[0], { cx: 0, w: live[0].contentW })
        else if (live.length === 2) {
            const L = live.find(h => h.kind === "timer") ?? live[0], R = live.find(h => h !== L)
            const wl = L.contentW, wr = R.contentW, tot = wl + centerGroup.gap + wr
            out.set(L, { cx: -tot / 2 + wl / 2, w: wl })
            out.set(R, { cx: tot / 2 - wr / 2, w: wr })
        }
        return out
    }
    // A settled half follows its content's width (220 ms)
    function relayout(instant) {
        if (!instant && clock < busy) return
        for (const [h, t] of targets()) {
            if (instant) { snap(h, "cx", t.cx); snap(h, "w", t.w); continue }
            if (Math.abs(h.tr.cx.to - t.cx) > 0.5) go(h, "cx", t.cx, 220)
            if (Math.abs(h.tr.w.to - t.w) > 0.5)   go(h, "w", t.w, 220)
        }
    }
    onGapChanged: relayout(false)

    // New content in a half fades in (the width follows through relayout)
    function swap(h, kind, instant) {
        h.kind = kind
        snap(h, "c", instant ? 1 : 0)
        if (!instant) go(h, "c", 1, 220)
    }

    function split(X, Y, kind, instant) {
        Y.dying = false
        Y.kind  = kind
        snap(Y, "cx", X.cx); snap(Y, "w", X.bw); snap(Y, "h", X.bh); snap(Y, "c", 0)
        const T = targets()
        if (instant) {
            for (const [h, t] of T) { snap(h, "cx", t.cx); snap(h, "w", t.w); snap(h, "h", 40); snap(h, "c", 1) }
            return
        }
        // Pinch: both get a little shallower mid-way, then snap apart with an overshoot
        for (const [h, t] of T) {
            go(h, "cx", t.cx, 640, "outBack:1.9")
            go(h, "w", t.w, 420)
            go(h, "h", 40, 640, "linear", 0, -7)
        }
        go(Y, "c", 1, 220, "outCubic", 300)
        busy = clock + 680
    }

    // Zip back: both slide together at full size and fuse from the top edge,
    // then the leaving half is swallowed with a gulp
    function join(D, Z, instant) {
        D.dying = true
        const t = targets().get(Z)
        if (instant) {
            D.kind = ""; D.dying = false
            snap(Z, "cx", t.cx); snap(Z, "w", t.w); snap(Z, "h", 40)
            return
        }
        go(D, "c", 0, 140)
        go(D, "cx", t.cx, 420, "inOutCubic"); go(Z, "cx", t.cx, 420, "inOutCubic")
        go(Z, "w", t.w, 420, "inOutCubic");   go(Z, "h", 40, 420, "linear", 300, 6)
        go(D, "w", 0, 220, "inCubic", 380);   go(D, "h", 24, 220, "inCubic", 380)
        busy = clock + 740
    }

    function sync(instant) {
        if (!h0 || !h1) return
        if (!instant && clock < busy) return   // settle() comes back
        const want = wanted
        let live = [h0, h1].filter(h => h.live && !h.dying)
        if (!live.length) {
            swap(h0, want[0], true)
            live = [h0]
            relayout(true)
        }
        if (live.length === 1 && want.length === 1) {
            if (live[0].kind !== want[0]) swap(live[0], want[0], instant)
            relayout(instant)
        } else if (live.length === 1) {
            const X = live[0], Y = X === h0 ? h1 : h0
            if (!want.includes(X.kind)) swap(X, want[0], instant)
            split(X, Y, want.find(k => k !== X.kind), instant)
        } else if (want.length === 1) {
            // Both ended at once: the stopwatch half goes, the other turns into the title
            const D = live.find(h => !want.includes(h.kind) && h.kind === "stopwatch")
                   ?? live.find(h => !want.includes(h.kind))
            const Z = live.find(h => h !== D)
            if (!want.includes(Z.kind)) swap(Z, want[0], instant)
            join(D, Z, instant)
        } else {
            relayout(instant)
        }
    }

    // The clock stopped: drop swallowed halves and catch up with what changed
    function settle() {
        for (const h of [h0, h1]) if (h && h.dying) { h.kind = ""; h.dying = false }
        busy = 0
        moving = false
        sync(false)
    }

    Component.onCompleted: { sync(true); poll(tracking) }

    // ── HALVES ────────────────────────────────────────────────────────────────
    Loader { id: l0; sourceComponent: halfComp }
    Loader { id: l1; sourceComponent: halfComp }
    readonly property Item h0: l0.item
    readonly property Item h1: l1.item

    Component {
        id: halfComp

        Item {
            id: half

            property string kind:  ""      // "title" | "timer" | "stopwatch"; "" = unused
            property bool   dying: false   // being swallowed by the other half
            property var    tr: ({ cx: centerGroup.track(0), w: centerGroup.track(0),
                                   h: centerGroup.track(40), c: centerGroup.track(1) })

            readonly property bool  live:     kind !== ""
            readonly property real  cx:       centerGroup.val(tr.cx, centerGroup.clock)
            readonly property real  bw:       Math.max(0, centerGroup.val(tr.w, centerGroup.clock))
            readonly property real  bh:       Math.max(0, centerGroup.val(tr.h, centerGroup.clock))
            readonly property real  bc:       Math.max(0, Math.min(1, centerGroup.val(tr.c, centerGroup.clock)))
            readonly property real  contentW: content.item ? content.item.implicitWidth + 32 : 0
            readonly property bool  isChip:   kind === "timer" || kind === "stopwatch"
            readonly property color tint:     kind === "timer" && content.item ? content.item.tint : "transparent"
            readonly property bool  urgent:   kind === "timer" && content.item ? content.item.urgent : false

            onContentWChanged: if (live && !dying) centerGroup.relayout(false)

            x:       centerGroup.width / 2 + cx - bw / 2
            width:   bw
            height:  centerGroup.height
            visible: live && bw > 0.5

            // Pills style: the pill (34 px at full height) and a finished timer's tint
            Rectangle {
                anchors.centerIn: parent
                width:  parent.width
                height: 34 * half.bh / 40
                radius: height / 2
                color:  Svc.BarStyle.pillBg

                Rectangle {
                    anchors.fill: parent
                    radius:  parent.radius
                    visible: !Svc.BarStyle.merged
                    color:   half.tint
                }
            }

            Item {
                anchors.fill: parent
                clip:    true
                opacity: half.bc

                Loader {
                    id: content
                    anchors.centerIn: parent
                    sourceComponent: half.isChip ? chipComp
                                   : half.kind === "class" ? classComp
                                   : half.kind === "title" ? titleComp : null
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled:         half.isChip && !half.dying
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                cursorShape:     Qt.PointingHandCursor
                onClicked: (mouse) => centerGroup.act(half.kind, mouse.button)
            }

            Component {
                id: classComp
                ClassChip {
                    cls:       centerGroup.currentClass
                    nowMs:     centerGroup.nowMs
                    textColor: centerGroup.textColor
                }
            }

            Component {
                id: chipComp
                TimerChip {
                    kind:      half.kind
                    timer:     half.kind === "timer" ? centerGroup.shownTimer : null
                    more:      half.kind === "timer" ? Math.max(0, centerGroup.svc.timers.length - 1) : 0
                    textColor: centerGroup.textColor
                }
            }
        }
    }

    // ── TITLE / TRACK ─────────────────────────────────────────────────────────
    Component {
        id: titleComp

        Item {
            implicitWidth:  centerGroup.isPlaying ? mediaRow.implicitWidth : Math.min(titleText.implicitWidth, 500)
            implicitHeight: 22

            // Active window title
            Text {
                id: titleText
                anchors.centerIn: parent
                visible:        !centerGroup.isPlaying
                text:           Hyprland.activeToplevel?.title ?? "Desktop"
                font.family:    Theme.textFont
                font.weight:    Font.DemiBold
                font.pixelSize: 15
                color:          centerGroup.textColor
                width:          Math.min(implicitWidth, 500)
                elide:          Text.ElideRight
            }

            // Media player row
            RowLayout {
                id: mediaRow
                anchors.centerIn: parent
                visible:  centerGroup.isPlaying
                spacing:  10

                Item {
                    Layout.preferredWidth:  22
                    Layout.preferredHeight: 22

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            fillColor:   "transparent"
                            strokeColor: Qt.alpha(Theme.fgMain, 0.15)
                            strokeWidth: 2
                            PathAngleArc { centerX: 11; centerY: 11; radiusX: 10; radiusY: 10; startAngle: 0; sweepAngle: 360 }
                        }
                        ShapePath {
                            fillColor:   "transparent"
                            strokeColor: Theme.accent
                            strokeWidth: 2
                            capStyle:    ShapePath.RoundCap
                            PathAngleArc {
                                centerX: 11; centerY: 11; radiusX: 10; radiusY: 10
                                startAngle: -90
                                sweepAngle: 360 * Math.max(0.005, centerGroup.progress)
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text:           "󰎇"
                        font.family:    Theme.iconFont
                        font.pixelSize: 11
                        color:          Theme.accent
                    }
                }

                Text {
                    text:           centerGroup.trackTitle + " - " + centerGroup.trackArtist
                    textFormat:     Text.StyledText
                    font.family:    Theme.textFont
                    font.weight:    Font.DemiBold
                    font.pixelSize: 15
                    color:          centerGroup.textColor
                    Layout.maximumWidth: 350
                    elide:          Text.ElideRight
                }

                // Equalizer
                Row {
                    Layout.preferredHeight: 13
                    Layout.alignment:       Qt.AlignVCenter
                    spacing: 2

                    Repeater {
                        model: 3
                        Rectangle {
                            required property int index
                            anchors.bottom: parent.bottom
                            width:  3
                            height: 4 + 9 * centerGroup.eq[index]
                            radius: 1.5
                            color:  Theme.accent
                        }
                    }
                }
            }
        }
    }
}
