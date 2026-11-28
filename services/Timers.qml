pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Timers — countdown timers (several at once, optionally named, a preset may be
// a sequence of steps like Pomodoro) and one stopwatch. Ends are wall-clock
// timestamps kept in $XDG_STATE_HOME/quickshell/timers.json, so everything
// survives a shell restart. One tick, aligned to the next whole second of what
// is shown, runs only while something runs. A finished timer rings through
// pw-play, past the notification server so DND can't mute it, until it's
// dismissed (30 s at most). IPC: `qs ipc call timer …`.

Singleton {
    id: root

    readonly property string stateDir:  (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell"
    readonly property string stateFile: stateDir + "/timers.json"
    // A soft synthesized marimba (G4 → B4 → D5), picked by ear; the stock
    // freedesktop alarm was too shrill even pitched down
    readonly property string sound:     Quickshell.shellDir + "/assets/sounds/timer-alarm.oga"

    readonly property int maxSec:     100 * 3600   // longest step parse()/start() accept
    readonly property int recentMax:  8
    readonly property int recentMinSec: 10           // shorter starts aren't remembered in `recent`
    readonly property int ringMaxMs:  30000        // a done alarm stops on its own after this
    readonly property int ringGapMs:  800          // pause between plays of the (6 s) clip
    readonly property int chimeMs:    1500         // a sequence step's short ring
    readonly property int lateRingMs: 10 * 60000   // ended while qs was down: ring only if this recent

    readonly property var defaultPresets: [
        { name: "Pomodoro", steps: [1500, 300, 1500, 300] },
        { name: "Tea",      steps: [240] },
        { name: "Eggs",     steps: [480] }
    ]

    // ── PUBLIC STATE ──────────────────────────────────────────────────────────
    // Wall-clock ms, refreshed by the tick (1 Hz) and on every action; bind
    // remaining()/progress()/stopwatch.elapsedMs through it
    property real now: Date.now()

    // Countdowns, as immutable objects (a change replaces the object and the
    // array): { id, name, steps: [sec], step, total, endsAt, left, paused, done,
    // doneAt, createdAt }. `total` is the current step's length in seconds incl.
    // added time, `endsAt` its wall-clock end (running), `left` the ms left
    // (paused). Order: done (oldest first), running (soonest end first), paused
    // (least left first): stable while time passes, so timers[0] is the one to show
    readonly property var timers: _list.slice().sort(_order)
    readonly property var next: {   // the running timer that ends first, or null
        let best = null
        for (const t of _list)
            if (!t.paused && !t.done && (!best || t.endsAt < best.endsAt)) best = t
        return best
    }
    readonly property var  doneTimers: timers.filter(t => t.done)   // finished, not dismissed
    readonly property bool hasTimers:  _list.length > 0
    readonly property bool active:     hasTimers || stopwatch.active
    property bool          ringing:    false                         // the alarm sound is playing

    property var presets: []   // [{ name, steps: [sec] }], user-defined, persisted
    property var recent:  []   // [{ name, steps }], last used first, at most recentMax

    signal finished(int id)      // a timer's last step ended (also once on load, see _load)
    signal stepAdvanced(int id)  // a sequence moved on to its next step

    readonly property QtObject stopwatch: QtObject {
        property bool running:   false
        property real startedAt: 0    // wall ms of the last start / resume
        property real baseMs:    0    // elapsed before that
        property var  laps:      []   // [{ n, lapMs, totalMs }], oldest first

        readonly property real elapsedMs: baseMs + (running ? Math.max(0, root.now - startedAt) : 0)
        readonly property real lapMs:     elapsedMs - (laps.length ? laps[laps.length - 1].totalMs : 0)
        readonly property bool active:    running || baseMs > 0 || laps.length > 0
        // Indices into laps, -1 until there are two laps to compare
        readonly property int  fastest:   root._extremeLap(laps, (a, b) => a < b)
        readonly property int  slowest:   root._extremeLap(laps, (a, b) => a > b)
    }

    // ── READING A TIMER ───────────────────────────────────────────────────────
    function get(id)         { return _list.find(t => t.id === id) ?? null }
    function isRunning(t)    { return !!t && !t.paused && !t.done }
    function remainingMs(t) {
        if (!t || t.done) return 0
        return t.paused ? t.left : Math.max(0, t.endsAt - root.now)
    }
    function remaining(t)    { return Math.ceil(remainingMs(t) / 1000) }   // whole seconds, as shown
    function progress(t) {   // 0 → 1 through the current step
        if (!t || t.done || t.total <= 0) return 1
        return Math.min(1, Math.max(0, 1 - remainingMs(t) / (t.total * 1000)))
    }

    // ── FORMATTING ────────────────────────────────────────────────────────────
    function _pad(n) { return n < 10 ? "0" + n : String(n) }
    function fmt(sec) {   // 245 → "4:05", 3723 → "1:02:03"
        sec = Math.max(0, Math.round(sec))
        const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), s = sec % 60
        return h > 0 ? h + ":" + _pad(m) + ":" + _pad(s) : m + ":" + _pad(s)
    }
    function fmtMs(ms) {   // stopwatch: 62345 → "1:02.34"
        ms = Math.max(0, Math.floor(ms))
        return fmt(Math.floor(ms / 1000)) + "." + _pad(Math.floor(ms % 1000 / 10))
    }

    // ── PARSING ───────────────────────────────────────────────────────────────
    // Spotlight's input: "4m tea", "1h20m", "90" (bare number = minutes),
    // "1:30" (m:ss), "1:02:03", "4 min", "25m 5m 25m 5m pomodoro". Every
    // duration is a step, the other words make the name. null without a duration
    readonly property string _units: "hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s"
    function _unitSec(u) { return u[0] === "h" ? 3600 : u[0] === "m" ? 60 : 1 }
    function _durationOf(tok) {   // seconds, or -1 when tok isn't a duration
        if (/^\d+(?:[.,]\d+)?$/.test(tok)) return Math.round(parseFloat(tok.replace(",", ".")) * 60)
        if (/^\d+(?::\d{1,2}){1,2}$/.test(tok)) {
            const p = tok.split(":").map(Number)
            if (p.slice(1).some(v => v > 59)) return -1
            return p.reduce((acc, v) => acc * 60 + v, 0)
        }
        const re = new RegExp("(\\d+(?:[.,]\\d+)?)(" + _units + ")", "g")
        let sec = 0, used = 0, m
        while ((m = re.exec(tok)) !== null) {
            if (m.index !== used) return -1
            sec += parseFloat(m[1].replace(",", ".")) * _unitSec(m[2])
            used = re.lastIndex
        }
        return used > 0 && used === tok.length ? Math.round(sec) : -1
    }
    function parse(text) {
        const words = String(text ?? "").trim().split(/\s+/).filter(w => w !== "")
        const unitWord = new RegExp("^(" + _units + ")$")
        const steps = [], name = []
        for (let i = 0; i < words.length; i++) {
            const tok = words[i].toLowerCase()
            let sec
            // "4 min": a number and a separate unit word
            if (/^\d+(?:[.,]\d+)?$/.test(tok) && i + 1 < words.length && unitWord.test(words[i + 1].toLowerCase()))
                sec = _durationOf(tok + words[++i].toLowerCase())
            else
                sec = _durationOf(tok)
            if (sec > maxSec) return null
            if (sec > 0) steps.push(sec)
            else         name.push(words[i])
        }
        return steps.length ? { steps: steps, name: name.join(" ") } : null
    }

    // ── COUNTDOWN ACTIONS ─────────────────────────────────────────────────────
    // Starts a timer; `steps` is seconds or an array of them (a sequence).
    // Returns its id, or -1 when no step is valid
    function start(steps, name) {
        if (!Array.isArray(steps)) steps = [steps]
        steps = steps.map(s => Math.round(Number(s))).filter(s => s > 0 && s <= maxSec)
        if (!steps.length) return -1
        name = String(name ?? "").trim()
        const n = Date.now()
        const t = { id: root._nextId++, name: name, steps: steps, step: 0, total: steps[0],
                    endsAt: n + steps[0] * 1000, left: 0, paused: false, done: false,
                    doneAt: 0, createdAt: n }
        _remember(steps, name)
        _commit(_list.concat([t]))
        return t.id
    }
    function pause(id) {
        return _replace(id, t => {
            if (t.paused || t.done) return null
            t.paused = true
            t.left   = Math.max(0, t.endsAt - Date.now())
            return t
        })
    }
    function resume(id) {
        return _replace(id, t => {
            if (!t.paused || t.done) return null
            t.paused = false
            t.endsAt = Date.now() + t.left
            t.left   = 0
            return t
        })
    }
    function toggle(id) {
        const t = get(id)
        return t && t.paused ? resume(id) : pause(id)
    }
    // Adds time; on a done timer it restarts that timer for `sec`
    function addTime(id, sec) {
        sec = Math.round(Number(sec))
        if (!(sec > 0)) return false
        const wasDone = get(id)?.done ?? false
        const ok = _replace(id, t => {
            if (t.done) {
                t.done = false; t.doneAt = 0; t.paused = false
                t.total  = sec
                t.endsAt = Date.now() + sec * 1000
            } else {
                t.total += sec
                if (t.paused) t.left += sec * 1000
                else          t.endsAt += sec * 1000
            }
            return t
        })
        if (ok && wasDone) _quietIfNoneDone()
        return ok
    }
    function cancel(id) {
        const t = get(id)
        if (!t) return false
        _commit(_list.filter(x => x.id !== id))
        if (t.done) _quietIfNoneDone()
        return true
    }
    function dismiss(id) {
        const t = get(id)
        return !!t && t.done && cancel(id)
    }
    // Stops the alarm sound; the done timers stay waiting (the done popup's Esc)
    function silence() { _stopRing() }
    function dismissAll() {
        _stopRing()
        if (_list.some(t => t.done)) _commit(_list.filter(t => !t.done))
    }

    // ── PRESETS ───────────────────────────────────────────────────────────────
    // Replaces a preset of the same name (case-insensitive)
    function addPreset(name, steps) {
        name = String(name ?? "").trim()
        if (!Array.isArray(steps)) steps = [steps]
        steps = steps.map(s => Math.round(Number(s))).filter(s => s > 0 && s <= maxSec)
        if (!name || !steps.length) return false
        const key = name.toLowerCase()
        const p = { name: name, steps: steps }
        const at = presets.findIndex(x => x.name.toLowerCase() === key)
        presets = at < 0 ? presets.concat([p]) : presets.map((x, i) => i === at ? p : x)
        _save()
        return true
    }
    function removePreset(name) {
        const key = String(name ?? "").trim().toLowerCase()
        const kept = presets.filter(x => x.name.toLowerCase() !== key)
        if (kept.length === presets.length) return false
        presets = kept
        _save()
        return true
    }
    // ── RECENT ────────────────────────────────────────────────────────────────
    // Removes a recent entry (same name, case-insensitive, and steps); returns
    // its index for restoreRecent(), or -1 when there was none
    function removeRecent(name, steps) {
        const key = String(name ?? "").trim().toLowerCase() + "|" + (Array.isArray(steps) ? steps : [steps]).join(",")
        const at = recent.findIndex(x => x.name.toLowerCase() + "|" + x.steps.join(",") === key)
        if (at < 0) return -1
        recent = recent.filter((x, i) => i !== at)
        _save()
        return at
    }
    // Undo of removeRecent: puts the entry back at `at`
    function restoreRecent(name, steps, at) {
        removeRecent(name, steps)   // never twice
        const r = recent.slice()
        r.splice(Math.max(0, Math.min(r.length, at)), 0, { name: String(name ?? "").trim(), steps: steps })
        recent = r.slice(0, recentMax)
        _save()
    }
    function startPreset(name) {
        const key = String(name ?? "").trim().toLowerCase()
        const p = presets.find(x => x.name.toLowerCase() === key)
        return p ? start(p.steps, p.name) : -1
    }

    // ── STOPWATCH ACTIONS ─────────────────────────────────────────────────────
    function stopwatchStart() {   // from zero or from a pause
        if (stopwatch.running) return
        root.now = Date.now()
        stopwatch.startedAt = root.now
        stopwatch.running   = true
        _afterChange(true)
    }
    function stopwatchPause() {
        if (!stopwatch.running) return
        root.now = Date.now()
        stopwatch.baseMs += Math.max(0, root.now - stopwatch.startedAt)
        stopwatch.running = false
        _afterChange(true)
    }
    function stopwatchToggle() { stopwatch.running ? stopwatchPause() : stopwatchStart() }
    function stopwatchLap() {
        if (!stopwatch.running) return
        root.now = Date.now()
        const total = stopwatch.elapsedMs
        const prev  = stopwatch.laps.length ? stopwatch.laps[stopwatch.laps.length - 1].totalMs : 0
        stopwatch.laps = stopwatch.laps.concat([{ n: stopwatch.laps.length + 1, lapMs: total - prev, totalMs: total }])
        _afterChange(true)
    }
    function stopwatchReset() {
        stopwatch.running   = false
        stopwatch.startedAt = 0
        stopwatch.baseMs    = 0
        stopwatch.laps      = []
        _afterChange(true)
    }
    function _extremeLap(laps, better) {
        if (laps.length < 2) return -1
        let best = 0
        for (let i = 1; i < laps.length; i++)
            if (better(laps[i].lapMs, laps[best].lapMs)) best = i
        return best
    }

    // ── INTERNALS ─────────────────────────────────────────────────────────────
    property var  _list:   []
    property int  _nextId: 1
    property bool _loaded: false   // nothing is written before the state file was read

    function _order(a, b) {
        const rank = t => t.done ? 0 : t.paused ? 2 : 1
        if (rank(a) !== rank(b)) return rank(a) - rank(b)
        const key = t => t.done ? t.doneAt : t.paused ? t.left : t.endsAt
        return key(a) - key(b) || a.id - b.id
    }

    // Applies fn to a copy of the timer; fn returns null to change nothing
    function _replace(id, fn) {
        let hit = false
        const list = _list.map(t => {
            if (t.id !== id) return t
            const r = fn(Object.assign({}, t))
            if (r) hit = true
            return r || t
        })
        if (hit) _commit(list)
        return hit
    }
    function _commit(list) {
        root._list = list
        _afterChange(true)
    }
    function _afterChange(save) {
        root.now = Date.now()
        _schedule()
        if (save) _save()
    }

    function _remember(steps, name) {
        // Tests and accidental starts would only crowd the grid
        if (steps.reduce((a, b) => a + b, 0) < recentMinSec) return
        const key = name.toLowerCase() + "|" + steps.join(",")
        const r = recent.filter(x => x.name.toLowerCase() + "|" + x.steps.join(",") !== key)
        recent = [{ name: name, steps: steps }].concat(r).slice(0, recentMax)
    }

    // ── TICK ──────────────────────────────────────────────────────────────────
    // Single-shot, re-armed to the next whole second of the soonest-ending
    // countdown and of the stopwatch (+2 ms so ceil/floor have flipped). The
    // soonest end is always on that boundary, so finishing is never late
    Timer {
        id: tick
        repeat: false
        onTriggered: {
            root.now = Date.now()
            root._advance(false)
            root._schedule()
        }
    }
    function _schedule() {
        const n = Date.now()
        let delay = Infinity
        const nx = root.next
        if (nx) delay = Math.min(delay, ((nx.endsAt - n) % 1000 + 1000) % 1000 || 1000)
        if (stopwatch.running) {
            const e = stopwatch.baseMs + Math.max(0, n - stopwatch.startedAt)
            delay = Math.min(delay, 1000 - e % 1000)
        }
        if (delay === Infinity) { tick.stop(); return }
        tick.interval = Math.max(1, Math.ceil(delay) + 2)
        tick.restart()
    }

    // Moves running timers whose step end passed: on to the next step, or done.
    // On load the steps missed while qs was down pass silently, and only an end
    // in the last lateRingMs rings
    function _advance(loading) {
        const n = Date.now()
        let changed = false
        const stepped = [], ended = []
        const list = _list.map(t => {
            if (t.paused || t.done || t.endsAt > n) return t
            t = Object.assign({}, t)
            while (!t.done && t.endsAt <= n) {
                if (t.step < t.steps.length - 1) {
                    t.step  += 1
                    t.total  = t.steps[t.step]
                    t.endsAt += t.total * 1000
                    if (!loading && t.endsAt > n) stepped.push(t.id)
                } else {
                    t.done   = true
                    t.doneAt = t.endsAt
                    if (!loading || n - t.doneAt < root.lateRingMs) ended.push(t.id)
                }
            }
            changed = true
            return t
        })
        if (!changed) return false
        root._list = list
        root.now   = n
        _save()
        if (ended.length) _ring()
        else if (stepped.length) _chime()
        for (const id of stepped) root.stepAdvanced(id)
        for (const id of ended)   root.finished(id)
        return true
    }

    // ── ALARM SOUND ───────────────────────────────────────────────────────────
    // pw-play (PipeWire) with paplay as the fallback; exec so a kill stops the
    // player itself
    readonly property string _playScript: `
        src=$1
        [ -f "$src" ] || exit 3
        command -v pw-play >/dev/null && exec pw-play "$src"
        exec paplay "$src"`
    Process {
        id: player
        command: ["sh", "-c", root._playScript, "sh", root.sound]
        onExited: (code) => {
            if (code === 3) { console.warn("Timers: missing alarm sound", root.sound); root._stopRing(); return }
            if (root.ringing) gap.restart()
        }
    }
    Timer { id: gap;       interval: root.ringGapMs; onTriggered: if (root.ringing) player.running = true }
    Timer { id: ringLimit; interval: root.ringMaxMs; onTriggered: root._stopRing() }
    Timer { id: chimeCut;  interval: root.chimeMs;   onTriggered: if (!root.ringing) player.running = false }

    function _ring() {
        root.ringing = true
        chimeCut.stop()
        ringLimit.restart()
        if (!player.running && !gap.running) player.running = true
    }
    function _chime() {
        if (root.ringing || player.running) return
        player.running = true
        chimeCut.restart()
    }
    // Another finished timer still waiting keeps the alarm going (within the
    // 30 s since the latest finish)
    function _quietIfNoneDone() { if (!_list.some(t => t.done)) _stopRing() }
    function _stopRing() {
        root.ringing = false
        ringLimit.stop()
        gap.stop()
        chimeCut.stop()
        player.running = false
    }

    // ── PERSISTENCE ───────────────────────────────────────────────────────────
    // The watch-free FileView reads once at startup; writes go through
    // Qt.callLater so a burst of changes is written once
    Process {
        running: true
        command: ["mkdir", "-p", root.stateDir]
        onExited: store.path = root.stateFile
    }
    FileView {
        id: store
        printErrors: false   // missing on first run
        onLoaded:     if (!root._loaded) root._load(text(), false)
        onLoadFailed: (error) => {
            if (root._loaded) return
            if (error !== FileViewError.FileNotFound) console.warn("Timers: can't read", root.stateFile, error)
            root._load("", error === FileViewError.FileNotFound)
        }
    }

    function _save() { if (root._loaded) Qt.callLater(root._write) }
    function _write() {
        store.setText(JSON.stringify({
            version:   1,
            nextId:    root._nextId,
            timers:    root._list,
            stopwatch: { running: stopwatch.running, startedAt: stopwatch.startedAt,
                         baseMs: stopwatch.baseMs, laps: stopwatch.laps },
            presets:   root.presets,
            recent:    root.recent
        }, null, 1) + "\n")
    }

    function _load(text, firstRun) {
        let s = {}
        if (text) {
            try { s = JSON.parse(text) } catch (e) { console.warn("Timers: bad state file, starting empty:", e) }
        }
        const steps = a => (Array.isArray(a) ? a : []).map(Number).filter(v => v > 0 && v <= root.maxSec)
        // Actions taken before the file was read (IPC, voice right at startup)
        // are kept on top of the loaded state, renumbered past its ids
        const early   = root._list
        const earlySw = stopwatch.active
        root._list = (Array.isArray(s.timers) ? s.timers : []).map(t => {
            const st = steps(t?.steps)
            if (!st.length || !(t.id > 0)) return null
            const step = Math.min(Math.max(0, t.step | 0), st.length - 1)
            return { id: t.id, name: String(t.name ?? ""), steps: st, step: step,
                     total: Number(t.total) > 0 ? Number(t.total) : st[step],
                     endsAt: Number(t.endsAt) || 0, left: Math.max(0, Number(t.left) || 0),
                     paused: !!t.paused, done: !!t.done, doneAt: Number(t.doneAt) || 0,
                     createdAt: Number(t.createdAt) || 0 }
        }).filter(t => t !== null)
        root._nextId = Math.max(Number(s.nextId) || 1, ...root._list.map(t => t.id + 1), 1)
        if (early.length)
            root._list = root._list.concat(early.map(t => Object.assign({}, t, { id: root._nextId++ })))

        const sw = s.stopwatch ?? {}
        if (!earlySw) {
            stopwatch.startedAt = Number(sw.startedAt) || 0
            stopwatch.baseMs    = Math.max(0, Number(sw.baseMs) || 0)
            stopwatch.laps      = Array.isArray(sw.laps) ? sw.laps : []
            stopwatch.running   = !!sw.running && stopwatch.startedAt > 0
        }

        const valid = a => (Array.isArray(a) ? a : [])
            .map(p => ({ name: String(p?.name ?? ""), steps: steps(p?.steps) }))
            .filter(p => p.steps.length)
        root.presets = firstRun ? root.defaultPresets : valid(s.presets).filter(p => p.name)
        root.recent  = valid(s.recent).slice(0, root.recentMax)

        root._loaded = true
        root._advance(true)
        _afterChange(firstRun || early.length > 0 || earlySw)
    }

    // ── IPC ───────────────────────────────────────────────────────────────────
    // For testing and voice commands. `start` takes a bare number as seconds
    // (unlike parse(), where it means minutes), anything else goes through parse()
    IpcHandler {
        target: "timer"

        function start(spec: string): string {
            const s = spec.trim()
            const p = /^\d+$/.test(s) ? { steps: [Number(s)], name: "" } : root.parse(s)
            const id = p ? root.start(p.steps, p.name) : -1
            return id > 0 ? "started " + id : "can't parse: " + spec
        }
        // The running timer that ends first
        function pause(): string {
            const t = root.next
            return t && root.pause(t.id) ? "paused " + t.id : "no running timer"
        }
        // The newest paused timer
        function resume(): string {
            const t = root._list.filter(x => x.paused && !x.done).sort((a, b) => b.createdAt - a.createdAt)[0]
            return t && root.resume(t.id) ? "resumed " + t.id : "no paused timer"
        }
        // The running timer that ends first, else the newest paused one
        function cancel(): string {
            const t = root.next ?? root._list.filter(x => !x.done).sort((a, b) => b.createdAt - a.createdAt)[0]
            return t && root.cancel(t.id) ? "cancelled " + t.id : "no timer"
        }
        // The oldest finished timer
        function dismiss(): string {
            const t = root.doneTimers[0]
            return t && root.dismiss(t.id) ? "dismissed " + t.id : "no finished timer"
        }
        function dismissAll(): void      { root.dismissAll() }
        function stopwatchReset(): void  { root.stopwatchReset() }
        function stopwatchStart(): void  { root.stopwatchStart() }
        function stopwatchStop(): void   { root.stopwatchPause() }
        function stopwatchToggle(): void { root.stopwatchToggle() }
        function list(): string {
            return JSON.stringify({
                timers: root.timers.map(t => ({ id: t.id, name: t.name, remaining: root.remaining(t),
                                                 step: t.step, steps: t.steps, paused: t.paused, done: t.done })),
                stopwatch: { running: root.stopwatch.running, elapsedMs: Math.round(root.stopwatch.elapsedMs),
                             laps: root.stopwatch.laps },
                ringing: root.ringing
            })
        }
    }
}
