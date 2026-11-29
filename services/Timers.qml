pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Timers — countdown timers (several at once, optionally named, a preset may be
// a sequence of steps like Pomodoro), one stopwatch and alarms at a time of
// day (once, or on picked weekdays). Ends are wall-clock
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
    readonly property int alarmRingMaxMs: 5 * 60000 // a wake-up alarm rings longer
    readonly property int alarmPollMs: 30000       // the alarm check's longest sleep: a
                                                   // suspend stops Qt's timers, so a resume is caught this late at most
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
    property int           ringCapMs:  ringMaxMs                     // when the current ringing stops on its own

    property var presets: []   // [{ name, steps: [sec] }], user-defined, persisted
    property var recent:  []   // [{ name, steps }], last used first, at most recentMax

    signal finished(int id)      // a timer's last step ended or an alarm went off (also once on load, see _load)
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

    // Alarms, immutable objects like the timers: { kind: "alarm", id, name,
    // hour, minute, days: [0 = Sun … 6], enabled, nextAt, snoozeUntil, firing,
    // firedAt }. `days` empty = once (turns itself off when stopped). `nextAt`
    // is the next wall-clock ring (0 for a one-off that already rang),
    // `snoozeUntil` overrides it. Ids share the timers' counter, so an id names
    // one thing everywhere (TimerDone's hidden list, `finished`).
    // Order: by time of day
    readonly property var alarms: _alarms.slice().sort((a, b) => a.hour * 60 + a.minute - b.hour * 60 - b.minute || a.id - b.id)
    readonly property var firingAlarms: _alarms.filter(a => a.firing).sort((a, b) => a.firedAt - b.firedAt || a.id - b.id)
    readonly property var nextAlarm: {   // the enabled alarm that rings first, or null
        let best = null
        for (const a of _alarms)
            if (alarmDue(a) > 0 && (!best || alarmDue(a) < alarmDue(best))) best = a
        return best
    }

    // ── READING A TIMER ───────────────────────────────────────────────────────
    function get(id)         { return _list.find(t => t.id === id) ?? null }
    function getAlarm(id)    { return _alarms.find(a => a.id === id) ?? null }
    // A done timer or a ringing alarm: what the done curtain shows
    function isWaiting(id)   { return !!(get(id)?.done || getAlarm(id)?.firing) }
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

    function fmtClock(hour, minute) { return _pad(hour) + ":" + _pad(minute) }   // 7, 5 → "07:05"
    readonly property var dayNames: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    function daysLabel(days) {   // [] → "Once", [1..5] → "Weekdays", [1, 3] → "Mon, Wed"
        const d = days ?? []
        if (!d.length)      return "Once"
        if (d.length === 7) return "Every day"
        const key = d.join(",")
        if (key === "1,2,3,4,5") return "Weekdays"
        if (key === "0,6")       return "Weekends"
        return d.slice().sort((a, b) => (a + 6) % 7 - (b + 6) % 7).map(i => dayNames[i]).join(", ")
    }
    function untilLabel(ms) {   // "in 8 h 12 min", "in 5 min", "in under a minute"
        const min = Math.ceil(Math.max(0, ms) / 60000)
        if (min <= 1 && ms < 60000) return "in under a minute"
        const h = Math.floor(min / 60), m = min % 60
        return "in " + [h ? h + " h" : "", m ? m + " min" : ""].filter(x => x).join(" ")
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

    // Spotlight's alarm input: "7:30", "6.45 wake up", "8 mon-fri", "7:00 weekdays",
    // "9:30 sat,sun", "22:00 daily pills". The first time is the alarm (24 h), day
    // words pick the days, the rest is the name. null without a time
    readonly property var _dayFull: ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
    function _dayOf(tok) {   // 0–6, or -1
        if (tok.length < 2) return -1
        return _dayFull.findIndex(f => f.startsWith(tok) && (tok.length >= 3 || tok === "tu" || tok === "th" || tok === "sa" || tok === "su"))
    }
    function _daysOf(tok) {   // [days], or null when tok isn't a day word
        const named = { daily: [0, 1, 2, 3, 4, 5, 6], everyday: [0, 1, 2, 3, 4, 5, 6],
                        weekdays: [1, 2, 3, 4, 5], weekends: [0, 6], weekend: [0, 6] }
        if (named[tok]) return named[tok]
        const out = []
        for (const part of tok.split(",")) {
            const r = part.split("-")
            if (r.length > 2) return null
            const a = _dayOf(r[0]), b = r.length === 2 ? _dayOf(r[1]) : a
            if (a < 0 || b < 0) return null
            for (let i = a; ; i = (i + 1) % 7) { out.push(i); if (i === b) break }
        }
        return out.length ? out : null
    }
    function parseAlarm(text) {
        const words = String(text ?? "").trim().split(/\s+/).filter(w => w !== "")
        let time = null
        const days = new Set(), name = []
        for (const w of words) {
            const tok = w.toLowerCase()
            const m = /^(\d{1,2})(?:[:.](\d{2}))?$/.exec(tok)
            if (!time && m && +m[1] < 24 && +(m[2] ?? 0) < 60) { time = { hour: +m[1], minute: +(m[2] ?? 0) }; continue }
            const d = _daysOf(tok)
            if (d) { d.forEach(x => days.add(x)); continue }
            name.push(w)
        }
        if (!time) return null
        return { hour: time.hour, minute: time.minute, days: [...days].sort(), name: name.join(" ") }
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
        for (const a of firingAlarms) stopAlarm(a.id)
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

    // ── ALARM ACTIONS ─────────────────────────────────────────────────────────
    // The next wall-clock hour:minute after `after` on one of `days` (any day
    // when empty); built from local dates, so DST shifts land right
    function nextOccurrence(hour, minute, days, after) {
        const b = new Date(after)
        for (let off = 0; off <= 7; off++) {
            const d = new Date(b.getFullYear(), b.getMonth(), b.getDate() + off, hour, minute, 0, 0)
            if (d.getTime() > after && (!days.length || days.includes(d.getDay()))) return d.getTime()
        }
        return 0
    }
    function alarmDue(a) { return !a || !a.enabled ? 0 : a.snoozeUntil > 0 ? a.snoozeUntil : a.nextAt }

    function _cleanDays(days) {
        return [...new Set((Array.isArray(days) ? days : []).map(Number).filter(d => d >= 0 && d <= 6))].sort()
    }
    // Adds an alarm, or turns on the same one (time, days, name) if it exists.
    // Returns its id, or -1 for an invalid time
    function addAlarm(hour, minute, days, name) {
        hour = Math.round(Number(hour)); minute = Math.round(Number(minute))
        if (!(hour >= 0 && hour < 24 && minute >= 0 && minute < 60)) return -1
        days = _cleanDays(days)
        name = String(name ?? "").trim()
        const same = _alarms.find(a => a.hour === hour && a.minute === minute
                                       && a.days.join(",") === days.join(",") && a.name.toLowerCase() === name.toLowerCase())
        if (same) { if (!same.enabled) setAlarmEnabled(same.id, true); return same.id }
        const a = { kind: "alarm", id: root._nextId++, name: name, hour: hour, minute: minute, days: days,
                    enabled: true, nextAt: nextOccurrence(hour, minute, days, Date.now()),
                    snoozeUntil: 0, firing: false, firedAt: 0 }
        _commitAlarms(_alarms.concat([a]))
        return a.id
    }
    function setAlarmEnabled(id, on) {
        const was = getAlarm(id)?.firing ?? false
        const ok = _replaceAlarm(id, a => {
            if (on && a.enabled && !a.firing) return null
            if (!on && !a.enabled) return null
            a.enabled = on; a.snoozeUntil = 0; a.firing = false
            a.nextAt = on ? nextOccurrence(a.hour, a.minute, a.days, Date.now()) : 0
            return a
        })
        if (ok && was) _quietIfNoneDone()
        return ok
    }
    function toggleAlarm(id) { const a = getAlarm(id); return !!a && setAlarmEnabled(id, !a.enabled) }
    function setAlarmDays(id, days) {
        days = _cleanDays(days)
        return _replaceAlarm(id, a => {
            if (a.days.join(",") === days.join(",")) return null
            a.days = days
            // Also while ringing: a one-off turned repeating needs its next day
            if (a.enabled) a.nextAt = nextOccurrence(a.hour, a.minute, days, Date.now())
            return a
        })
    }
    // Returns the removed alarm for restoreAlarm(), or null
    function removeAlarm(id) {
        const a = getAlarm(id)
        if (!a) return null
        _commitAlarms(_alarms.filter(x => x.id !== id))
        if (a.firing) _quietIfNoneDone()
        return a
    }
    function restoreAlarm(a) {
        if (!a || getAlarm(a.id)) return
        const r = Object.assign({}, a, { firing: false, snoozeUntil: 0 })
        r.nextAt = r.enabled ? nextOccurrence(r.hour, r.minute, r.days, Date.now()) : 0
        _commitAlarms(_alarms.concat([r]))
    }
    function snoozeAlarm(id, minutes) {
        const ok = _replaceAlarm(id, a => {
            if (!a.firing) return null
            a.firing = false
            a.snoozeUntil = Date.now() + Math.max(1, Number(minutes) || 5) * 60000
            return a
        })
        if (ok) _quietIfNoneDone()
        return ok
    }
    // A ringing one-off turns off; a repeating one waits for its next day
    function stopAlarm(id) {
        const ok = _replaceAlarm(id, a => {
            if (!a.firing && !(a.snoozeUntil > 0)) return null
            a.firing = false; a.snoozeUntil = 0
            if (!a.days.length) { a.enabled = false; a.nextAt = 0 }
            else if (!a.nextAt) a.nextAt = nextOccurrence(a.hour, a.minute, a.days, Date.now())
            return a
        })
        if (ok) _quietIfNoneDone()
        return ok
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
    property var  _alarms: []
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
    function _replaceAlarm(id, fn) {
        let hit = false
        const list = _alarms.map(a => {
            if (a.id !== id) return a
            const r = fn(Object.assign({}, a))
            if (r) hit = true
            return r || a
        })
        if (hit) _commitAlarms(list)
        return hit
    }
    function _commitAlarms(list) {
        root._alarms = list
        _scheduleAlarms()
        _save()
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

    // ── ALARM CHECK ───────────────────────────────────────────────────────────
    // Its own single-shot timer, re-armed to the soonest due alarm but never
    // longer than alarmPollMs, so `now` (and the views bound to it) isn't
    // touched while only alarms wait
    Timer {
        id: alarmTick
        repeat: false
        onTriggered: { root._fireAlarms(false); root._scheduleAlarms() }
    }
    function _scheduleAlarms() {
        const nx = root.nextAlarm
        if (!nx) { alarmTick.stop(); return }
        alarmTick.interval = Math.max(1, Math.min(root.alarmPollMs, alarmDue(nx) - Date.now() + 20))
        alarmTick.restart()
    }
    // Rings the alarms whose time came. One missed by more than lateRingMs
    // (qs was down, the laptop slept) passes silently to its next day
    function _fireAlarms(loading) {
        const n = Date.now()
        const fired = []
        let changed = false
        const list = _alarms.map(a => {
            const due = alarmDue(a)
            if (!(due > 0) || due > n) return a
            a = Object.assign({}, a, { snoozeUntil: 0 })
            a.nextAt = a.days.length ? nextOccurrence(a.hour, a.minute, a.days, n) : 0
            if (n - due < root.lateRingMs) {
                a.firing = true; a.firedAt = due
                fired.push(a.id)
            } else if (!a.days.length && !a.firing) {
                a.enabled = false
            }
            changed = true
            return a
        })
        if (!changed) return false
        root._alarms = list
        _save()
        if (fired.length) _ring(root.alarmRingMaxMs)
        for (const id of fired) root.finished(id)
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
    Timer { id: ringLimit; interval: root.ringCapMs; onTriggered: root._stopRing() }
    Timer { id: chimeCut;  interval: root.chimeMs;   onTriggered: if (!root.ringing) player.running = false }

    // `cap`: how long it may ring; a longer ring already going keeps its cap
    function _ring(cap) {
        cap = cap ?? root.ringMaxMs
        // A short timer ending during a wake-up alarm doesn't extend its 5 min
        const restart = !root.ringing || cap >= root.ringCapMs
        if (restart) root.ringCapMs = cap
        root.ringing = true
        chimeCut.stop()
        if (restart) ringLimit.restart()
        if (!player.running && !gap.running) player.running = true
    }
    function _chime() {
        if (root.ringing || player.running) return
        player.running = true
        chimeCut.restart()
    }
    // Another finished timer still waiting keeps the alarm going (within the
    // 30 s since the latest finish)
    // An alarm left firing past its own cap no longer keeps the sound going
    function _quietIfNoneDone() {
        const n = Date.now()
        if (!_list.some(t => t.done) && !_alarms.some(a => a.firing && n - a.firedAt < root.alarmRingMaxMs)) _stopRing()
    }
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
            recent:    root.recent,
            alarms:    root._alarms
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
        const earlyAlarms = root._alarms
        const seen = new Set(root._list.map(t => t.id))
        root._alarms = (Array.isArray(s.alarms) ? s.alarms : []).map(a => {
            const hour = Number(a?.hour), minute = Number(a?.minute)
            if (!(a?.id > 0) || seen.has(a.id) || !(hour >= 0 && hour < 24 && minute >= 0 && minute < 60)) return null
            seen.add(a.id)
            const r = { kind: "alarm", id: a.id, name: String(a.name ?? ""), hour: hour, minute: minute,
                        days: root._cleanDays(a.days), enabled: !!a.enabled, nextAt: Number(a.nextAt) || 0,
                        snoozeUntil: Number(a.snoozeUntil) || 0, firing: !!a.firing, firedAt: Number(a.firedAt) || 0 }
            // Still ringing from before the restart only if that was recent
            if (r.firing && Date.now() - r.firedAt >= root.lateRingMs) {
                r.firing = false
                if (!r.days.length) r.enabled = false
            }
            return r
        }).filter(a => a !== null)
        root._nextId = Math.max(Number(s.nextId) || 1, ...root._list.map(t => t.id + 1),
                                ...root._alarms.map(a => a.id + 1), 1)
        if (early.length)
            root._list = root._list.concat(early.map(t => Object.assign({}, t, { id: root._nextId++ })))
        if (earlyAlarms.length)
            root._alarms = root._alarms.concat(earlyAlarms.map(a => Object.assign({}, a, { id: root._nextId++ })))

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
        root._fireAlarms(true)
        if (!root.ringing && root._alarms.some(a => a.firing)) _ring(root.alarmRingMaxMs)
        _scheduleAlarms()
        _afterChange(firstRun || early.length > 0 || earlySw || earlyAlarms.length > 0)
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
        // "7:30 mon-fri wake up", as typed in Spotlight
        function alarmAdd(spec: string): string {
            const p = root.parseAlarm(spec)
            const id = p ? root.addAlarm(p.hour, p.minute, p.days, p.name) : -1
            return id > 0 ? "alarm " + id + " at " + root.fmtClock(p.hour, p.minute) : "can't parse: " + spec
        }
        function alarmRemove(id: int): string { return root.removeAlarm(id) ? "removed " + id : "no alarm " + id }
        // The oldest ringing alarm
        function alarmStop(): string {
            const a = root.firingAlarms[0]
            return a && root.stopAlarm(a.id) ? "stopped " + a.id : "no ringing alarm"
        }
        function alarmSnooze(minutes: int): string {
            const a = root.firingAlarms[0]
            return a && root.snoozeAlarm(a.id, minutes > 0 ? minutes : 5) ? "snoozed " + a.id : "no ringing alarm"
        }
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
                alarms: root.alarms.map(a => ({ id: a.id, name: a.name, time: root.fmtClock(a.hour, a.minute),
                                                 days: a.days, enabled: a.enabled, firing: a.firing,
                                                 next: root.alarmDue(a) ? new Date(root.alarmDue(a)).toString() : "" })),
                ringing: root.ringing
            })
        }
    }
}
