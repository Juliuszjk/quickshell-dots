import QtQuick
import "../../services" as Svc
import "../../utils"

// TimerDone — what a finished timer shows (round-3 decisions): a curtain 2/5
// of the screen tall coming down from the top edge, liquid and fused with the
// bar in the merged styles, a separate card under the bar with pills; several
// finished timers stand side by side. It shows even under DND (it isn't a
// notification), not under the lock (the lock screen has its own Dismiss; it
// comes back after unlocking while timers are still done), and waits while
// `blocked` (the Dashboard is out, a fullscreen window covers the bar). Esc
// hides it and stops the alarm; the timers stay done in the bar. A ringing
// alarm (Svc.Timers alarms) stands in the curtain the same way, with Snooze /
// Stop. A sequence moving on to its next step gets a small popup for 4 s.
// Lives in the bar's surface (Bar.qml) so it shares the bar's blur, and BarGoo
// draws its liquid body from `bodies`.

Item {
    id: root

    property bool blocked: false

    readonly property bool merged: Svc.BarStyle.merged
    readonly property real barH:   Svc.BarStyle.barH

    // For Bar.qml: input region, keyboard, liquid bodies for BarGoo
    readonly property Item hitItem:       curtain.hitItem
    readonly property bool wantsKeyboard: curtain.shown
    readonly property var  bodies:        curtain.bodies.concat(stepSheet.bodies)

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int curtainW: 1180   // mockup C, up to three columns
    readonly property int colW:     340    // a fourth column widens it by this
    readonly property int maxCols:  4
    readonly property int stepMs:   4000   // the step popup's stay

    // ── WHICH TIMERS ──────────────────────────────────────────────────────────
    // Esc leaves the timers done but out of the curtain
    property var hiddenIds: []
    // A hidden timer that runs again (+1 min elsewhere) shows when it next ends
    Connections {
        target: Svc.Timers
        function onFiringAlarmsChanged() {
            const kept = root.hiddenIds.filter(id => Svc.Timers.isWaiting(id))
            if (kept.length !== root.hiddenIds.length) root.hiddenIds = kept
        }
        function onTimersChanged() {
            const kept = root.hiddenIds.filter(id => Svc.Timers.isWaiting(id))
            if (kept.length !== root.hiddenIds.length) root.hiddenIds = kept
        }
    }
    // Ids are unique across timers and alarms (Svc.Timers shares the counter)
    readonly property var waiting: Svc.Timers.doneTimers.concat(Svc.Timers.firingAlarms)
                                       .filter(t => !hiddenIds.includes(t.id))
    readonly property bool want:   waiting.length > 0 && !Svc.LockState.locked && !blocked

    // What the curtain shows, kept while it folds away; replaced only when the
    // set changes, so an unrelated timer action doesn't rebuild the columns
    property var shownTimers: []
    // (`want` may not have caught up yet when `waiting` empties, hence both)
    function syncShown() {
        if (!want || waiting.length === 0) return
        const key = waiting.map(t => t.id).join(",")
        if (key !== shownTimers.map(t => t.id).join(",")) shownTimers = waiting
    }
    onWaitingChanged: syncShown()
    onWantChanged:    syncShown()

    function hideCurtain() {
        root.hiddenIds = root.hiddenIds
            .filter(id => Svc.Timers.isWaiting(id))
            .concat(root.shownTimers.map(t => t.id))
        Svc.Timers.silence()
    }

    // ── ALARM CLOCK ───────────────────────────────────────────────────────────
    // When the alarm (re)started and stopped: the counter to the 30 s cap and
    // the pulse's phase. The service rings in the background, under the lock too
    property real ringStart: 0
    property real ringStop:  0
    Connections {
        target: Svc.Timers
        function onRingingChanged() {
            if (Svc.Timers.ringing) root.ringStart = Date.now()
            else root.ringStop = Date.now()
        }
        // A new finish restarts the cap while it rings; a repeating alarm hidden
        // with Esc yesterday comes back when it rings again
        function onFinished(id) {
            if (Svc.Timers.ringing) root.ringStart = Date.now()
            if (root.hiddenIds.includes(id)) root.hiddenIds = root.hiddenIds.filter(x => x !== id)
        }
        function onStepAdvanced(id) { root.showStep(id) }
    }
    Component.onCompleted: if (Svc.Timers.ringing) ringStart = Date.now()

    readonly property bool ringing: Svc.Timers.ringing
    readonly property real capSec:  Svc.Timers.ringCapMs / 1000
    readonly property string alarmText: {
        if (ringing) return `Alarm ${Svc.Timers.fmt(Math.floor(Math.max(0, clock - ringStart) / 1000))} / ${Svc.Timers.fmt(capSec)}`
        if (ringStart > 0 && ringStop > ringStart)
            return `Alarm stopped after ${Svc.Timers.fmt(Math.min(capSec, Math.round((ringStop - ringStart) / 1000)))}`
        return ""
    }
    readonly property real beat: ringing ? ((clock - ringStart) % 1000 + 1000) % 1000 / 1000 : 0

    // The shared 60 fps clock, held only while the curtain rings or the step
    // popup counts down (CLAUDE.md Performance)
    property real clock: Date.now()
    readonly property bool ticking: (curtain.active && ringing) || stepSheet.active
    property bool _held: false
    onTickingChanged: {
        if (ticking && !_held) { Motion.acquire(); _held = true; clock = Date.now() }
        else if (!ticking && _held) { Motion.release(); _held = false }
    }
    Component.onDestruction: if (_held) Motion.release()
    Connections {
        target:  Motion
        enabled: root._held
        function onTick(dt) { root.clock = Date.now() }
    }

    // ── KEYS ──────────────────────────────────────────────────────────────────
    // Enter dismisses the first, Shift+Enter all, + / 5 add 1 / 5 min to the
    // first, Esc hides (mockup C's hints). An alarm first: Enter stops it,
    // S / + snooze 5 min
    // Keys typed into another app just as the curtain drops are swallowed
    // instead of acting on timers; only Esc works during the guard
    readonly property int keyGuardMs: 600
    property real keysFrom: 0
    focus: true
    Keys.onPressed: (event) => {
        const t = root.shownTimers[0]
        if (!curtain.shown || !t) return
        const k = event.key
        if (k === Qt.Key_Escape) root.hideCurtain()
        else if (Date.now() < root.keysFrom) {}
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (event.modifiers & Qt.ShiftModifier) Svc.Timers.dismissAll()
            else if (t.kind === "alarm") Svc.Timers.stopAlarm(t.id)
            else Svc.Timers.dismiss(t.id)
        }
        else if (t.kind === "alarm") {
            if (k === Qt.Key_S || k === Qt.Key_Plus || k === Qt.Key_Equal) Svc.Timers.snoozeAlarm(t.id, 5)
            else return
        }
        else if (k === Qt.Key_Plus || k === Qt.Key_Equal) Svc.Timers.addTime(t.id, 60)
        else if (k === Qt.Key_5) Svc.Timers.addTime(t.id, 300)
        else return
        event.accepted = true
    }

    // ── CURTAIN ───────────────────────────────────────────────────────────────
    Sheet {
        id: curtain
        shown:      root.want
        merged:     root.merged
        barH:       root.barH
        sheetW:     Math.min(root.width - 2 * root.barH,
                             root.curtainW + Math.max(0, Math.min(root.shownTimers.length, root.maxCols) - 3) * root.colW)
        sheetH:     Math.round(root.height * 2 / 5)
        padTop:     root.barH + 20
        cardPadTop: 28
        openMs:     620
        // A step popup it replaces doesn't come back after it
        onShownChanged: if (shown) {
            root.keysFrom = Date.now() + root.keyGuardMs
            root.forceActiveFocus(); root.stepOn = false; stepHide.stop()
        }

        Behavior on sheetW { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

        DoneView {
            anchors.fill: parent
            timers:    root.shownTimers
            ringing:   root.ringing
            beat:      root.beat
            alarmText: root.alarmText
            maxCols:   root.maxCols
            onAddTime:    (id, sec) => Svc.Timers.addTime(id, sec)
            onDismiss:    (id) => Svc.Timers.dismiss(id)
            onDismissAll: Svc.Timers.dismissAll()
            onSnooze:     (id, min) => Svc.Timers.snoozeAlarm(id, min)
            onStop:       (id) => Svc.Timers.stopAlarm(id)
        }
    }

    // ── SEQUENCE STEP ─────────────────────────────────────────────────────────
    // Not over the curtain, the lock, the Dashboard or a fullscreen window
    property var  stepTimer: null
    property real stepAt:    0
    property bool stepOn:    false
    function showStep(id) {
        if (Svc.LockState.locked || root.blocked || curtain.shown) return
        root.stepTimer = Svc.Timers.get(id)
        if (!root.stepTimer) return
        root.stepAt = Date.now()
        root.clock  = root.stepAt
        root.stepOn = true
        stepHide.restart()
    }
    Timer {
        id: stepHide
        interval: root.stepMs
        onTriggered: root.stepOn = false
    }

    Sheet {
        id: stepSheet
        shown:      root.stepOn && !curtain.shown && !Svc.LockState.locked && !root.blocked
        merged:     root.merged
        barH:       root.barH
        sheetW:     470
        sheetH:     128
        padTop:     50
        cardPadTop: 34
        openMs:     560

        StepView {
            anchors.fill: parent
            timer: root.stepTimer
            remain: 1 - (root.clock - root.stepAt) / root.stepMs
        }
    }
}
