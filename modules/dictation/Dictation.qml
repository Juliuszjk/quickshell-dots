import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../../services" as Svc
import "../../components" as Lib
import "../../utils"

// Dictation — the UI side of speech to text (Svc.Dictation talks to the daemon):
// the voice level and its scrolling history for the bar pill's and card's
// waveforms, the "Pasted" / "Copied" flash, the drag out of the bar (DragOverlay)
// and the pinned caption window (CaptionWindow). The bar's mic pill and card
// read this through Bar's `dictation` property. IPC: `qs ipc call dictation
// toggle|window|test|cancel`. Nothing ticks while idle or under the lock.

Scope {
    id: root

    readonly property var svc: Svc.Dictation

    // ── LEVEL AND HISTORY ─────────────────────────────────────────────────────
    // `live`: the voice moves things; samples are kept every 45 ms like the
    // mockup's waveform, newest last
    readonly property bool live:   svc.listening && !Svc.LockState.locked
    readonly property real level:  smoothLevel.value
    readonly property int  histN:  96
    property var hist: new Array(histN).fill(0)
    property real _acc: 0

    Lib.SmoothedValue {
        id: smoothLevel
        target:   root.live ? root.svc.level : 0
        duration: 280
    }

    onLiveChanged: {
        if (live) { root._acc = 0; Motion.acquire() }
        else Motion.release()
    }
    Component.onDestruction: if (live) Motion.release()
    Connections {
        target:  Motion
        enabled: root.live
        function onTick(dt) {
            root._acc += dt
            if (root._acc < 0.045) return
            const h = root.hist.slice()
            while (root._acc >= 0.045) { root._acc -= 0.045; h.push(root.level); h.shift() }
            root.hist = h
        }
    }
    // A new session starts with a flat line. `sessionMode` keeps the last
    // session's mode after the daemon has gone idle (the final may come after)
    property string _prevState:  "idle"
    property string sessionMode: ""
    Connections {
        target: root.svc
        function onStateChanged() {
            if (root._prevState !== "listening" && root._prevState !== "loading" && root.svc.listening) {
                root.hist = new Array(root.histN).fill(0)
                root.flash = ""
            }
            root._prevState = root.svc.state
        }
        function onModeChanged() { if (root.svc.mode !== "") root.sessionMode = root.svc.mode }
    }

    // ── FLASH AFTER A FINAL ───────────────────────────────────────────────────
    // "Pasted" or "Copied" in the pill (and the final text in the card) for a moment
    property string flash:     ""
    property string flashText: ""
    Timer {
        id: flashTimer
        interval: 1300
        onTriggered: root.flash = ""
    }

    // Click / shortcut mode: the card under the bar, and its final text for
    // the flash
    readonly property bool cardShown: (svc.mode === "type" && (svc.listening || svc.state === "transcribing"))
                                      || (flash !== "" && flashCard)
    property bool flashCard: false

    // ── DRAG OUT OF THE BAR ───────────────────────────────────────────────────
    // The pill's MouseArea keeps the pointer (Wayland's implicit grab) and feeds
    // global positions here; the overlay only draws (no input), so the window
    // under the pointer is the one the text goes to
    property bool    dragging:   false
    property var     dragScreen: null
    property var     _windowScreen: null   // where _autoOpen puts the next window (a drop on the bar)
    property real    dragX:      0    // global logical px
    property real    dragY:      0
    property bool    dropPending: false   // released elsewhere: waiting for the daemon's final
    property real    dropX:      0
    property real    dropY:      0
    property real    _probedX:   -1
    property real    _probedY:   -1

    signal dropped(bool onField)   // DragOverlay's exit animation
    signal dragCancelled()

    // A failed session stays in "error" until the next start or cancel
    readonly property bool startable: svc.available && (svc.state === "idle" || svc.state === "error")
    function canDrag() { return startable }

    function dragBegin(screen, gx, gy) {
        if (!canDrag()) return false
        root.dragScreen = screen
        root.dragX = gx; root.dragY = gy
        root.dragging = true
        root.dropPending = false
        Svc.Dictation.probeResult = null
        svc.start("drag")
        probeTimer.start()
        return true
    }
    function dragMove(gx, gy) {
        if (!root.dragging) return
        root.dragX = gx; root.dragY = gy
    }
    function dragEnd(gx, gy) {
        if (!root.dragging) return
        root.dragX = gx; root.dragY = gy
        probeTimer.stop()
        const p = svc.probeResult
        const onField = !!p && p.editable && Math.hypot(p.x - gx, p.y - gy) < 48
        // The daemon focuses the window under the drop point and pastes there;
        // `stop` waits a few frames so the bar's full-screen input mask is gone
        root.dragging = false
        root.dropX = gx; root.dropY = gy
        root.dropPending = true
        dropTimeout.restart()
        root.dropped(onField)
        stopDelay.restart()
    }
    Timer {
        id: stopDelay
        interval: 80
        onTriggered: root.svc.stop(root.dropX, root.dropY)
    }
    function dragCancel() {
        if (!root.dragging) return
        root.dragging = false
        probeTimer.stop()
        svc.cancel()
        root.dragCancelled()
    }
    // Dropped back on the bar: the caption window, like a click. The drag's
    // session can't change mode, so a new one starts; _autoOpen shows the window
    // once it runs (opened now, the cancel's `idle` would close it again)
    function dragToWindow() {
        if (!root.dragging) return
        root.dragging = false
        probeTimer.stop()
        root._windowScreen = root.dragScreen
        svc.cancel()
        svc.start("window")
        root.dragCancelled()
    }

    // ~8 Hz, only when the pointer moved
    Timer {
        id: probeTimer
        interval: 125
        repeat:   true
        triggeredOnStart: true
        onTriggered: {
            if (root.dragX === root._probedX && root.dragY === root._probedY) return
            root._probedX = root.dragX; root._probedY = root.dragY
            root.svc.probe(root.dragX, root.dragY)
        }
    }
    Timer {
        id: dropTimeout
        interval: 4000
        onTriggered: root.dropPending = false
    }

    Connections {
        target: root.svc
        function onFinalReceived(f) {
            if (f.openedWindow) {
                // The drag's screen only for this drop, not for later sessions
                const scr = root.dropPending && root.dragScreen ? root.dragScreen : root.focusedScreen()
                root.dropPending ? captionWindow.openAt(scr, root.dropX, root.dropY, "live")
                                 : captionWindow.openDefault(scr, "live")
            } else if (root.sessionMode !== "window" && root.sessionMode !== "test") {
                root.flashCard = root.sessionMode === "type"
                root.flash     = !f.text ? "Nothing heard" : f.pasted ? "Pasted" : "Copied"
                root.flashText = f.text
                flashTimer.restart()
            }
            root.dropPending = false
        }
        function onTestStarted(sentence) {
            if (!captionWindow.shown || captionWindow.kind !== "test") captionWindow.openDefault(root.focusedScreen(), "test")
        }
        // A window or test session started elsewhere (CLI, or running when the
        // shell started) gets its window too
        function onModeChanged()  { root._autoOpen() }
        function onStateChanged() { root._autoOpen() }
        function onAvailableChanged() { if (!root.svc.available) root.dragCancel() }
    }

    function _autoOpen() {
        if (root.dropPending || root.dragging || captionWindow.shown) return
        if (root.svc.busy && (root.svc.mode === "window" || root.svc.mode === "test")) {
            captionWindow.openDefault(root._windowScreen ?? root.focusedScreen(), root.svc.mode === "test" ? "test" : "live")
            root._windowScreen = null
        }
    }

    // The lock comes up mid-drag: nothing is placed
    Connections {
        target: Svc.LockState
        function onLockedChanged() { if (Svc.LockState.locked) root.dragCancel() }
    }

    // ── ACTIONS ───────────────────────────────────────────────────────────────
    function focusedScreen() {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    }
    function unavailableToast() {
        Svc.Toasts.show("󰍭", "Dictation unavailable", "The dictation service isn't running", false)
    }
    function toggle() {
        if (!svc.available) { unavailableToast(); return }
        if (svc.state === "error") svc.start("type")
        else svc.toggle()
    }
    // The mic pill's click: the caption window, or stops a session started
    // another way (the shortcut's typing into the focused field)
    function clickMic() {
        if (svc.busy && svc.mode !== "window" && svc.mode !== "test") { toggle(); return }
        toggleWindow()
    }
    // The caption window on its own (no drag): opens it listening, or closes it
    function toggleWindow() {
        if (captionWindow.shown) { captionWindow.close(); return }
        if (!svc.available) { unavailableToast(); return }
        if (svc.busy) return
        svc.start("window")
        captionWindow.openDefault(focusedScreen(), "live")
    }
    function startTest() {
        if (!svc.available) { unavailableToast(); return }
        if (svc.busy && svc.mode !== "test") return
        if (!svc.busy) svc.start("test")
        captionWindow.openDefault(focusedScreen(), "test")
    }

    // ── WINDOWS ───────────────────────────────────────────────────────────────
    DragOverlay {
        id: dragOverlay
        dictation: root
    }

    CaptionWindow {
        id: captionWindow
        dictation: root
    }

    // ── IPC ───────────────────────────────────────────────────────────────────
    IpcHandler {
        target: "dictation"

        function toggle(): void { root.toggle() }
        function window(): void { root.toggleWindow() }
        function test(): void   { root.startTest() }
        function cancel(): void {
            root.dragCancel()
            root.svc.cancel()
        }
        function status(): string {
            return JSON.stringify({ available: root.svc.available, state: root.svc.state, mode: root.svc.mode,
                                    elapsed: root.svc.elapsed, text: root.svc.text,
                                    window: captionWindow.shown ? captionWindow.kind : "",
                                    card: root.cardShown, flash: root.flash, level: root.level })
        }
    }
}
