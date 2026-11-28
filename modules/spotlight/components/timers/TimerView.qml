import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Svc
import "../../../../utils"

// TimerView — Spotlight's timer mode (variant A · ring). The ring shows the
// selected timer, or previews what the field holds ("4m tea", "25m 5m pomodoro",
// a preset name) or the highlighted preset tile; Enter starts it. The other
// timers circle it as mini rings in a rail on the right (variant B ·
// satellites), the grid below holds presets and recent durations. State and logic live in Svc.Timers; this only reads and calls it.

Item {
    id: root

    property string query: ""   // the search field's text in this mode

    signal clearQuery()         // something started: the field empties

    implicitHeight: col.implicitHeight

    // ── CLOCK ─────────────────────────────────────────────────────────────────
    // Smooth ring and the done / paused animations step on the shared Motion
    // clock, only while the view is shown and a timer exists
    property real nowMs: Date.now()
    readonly property bool animating: visible && Svc.Timers.hasTimers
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

    // ── READING TIMERS ────────────────────────────────────────────────────────
    function remMs(t)  { return !t || t.done ? 0 : t.paused ? t.left : Math.max(0, t.endsAt - nowMs) }
    function remSec(t) { return Math.ceil(remMs(t) / 1000) }
    function frac(t)   { return t.done ? 1 : t.total > 0 ? Math.min(1, remMs(t) / (t.total * 1000)) : 0 }
    function overSec(t) { return Math.max(0, Math.floor((nowMs - t.doneAt) / 1000)) }
    function last10(t) { return Svc.Timers.isRunning(t) && remMs(t) <= 10000 }
    // A looping 0 → 1 phase of `ms`, for the ripple, bell and breathing
    function phase(ms) { return (nowMs % ms) / ms }

    function durLabel(s) {   // 5400 → "1 h 30 min"
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), x = s % 60
        const p = []
        if (h) p.push(h + " h")
        if (m) p.push(m + " min")
        if (x) p.push(x + " s")
        return p.join(" ") || "0 s"
    }
    function stepsLabel(steps) {   // [1500, 300, 1500, 300] → "25·5·25·5 min"
        if (steps.length === 1) return durLabel(steps[0])
        return steps.every(s => s % 60 === 0) ? steps.map(s => s / 60).join("·") + " min"
                                              : steps.map(s => Svc.Timers.fmt(s)).join("·")
    }
    function title(t) { return t.name || stepsLabel(t.steps) }
    function clock(ms) { return Qt.formatTime(new Date(ms), "HH:mm") }

    // ── SELECTION ─────────────────────────────────────────────────────────────
    readonly property var timers:   Svc.Timers.timers
    property int selId: -1
    readonly property var selected: timers.find(t => t.id === selId) ?? timers[0] ?? null

    readonly property string q:     query.trim()
    readonly property var    parsed: q ? Svc.Timers.parse(q) : null

    // Presets first, then recent durations that aren't a preset; a typed word
    // that isn't a duration filters them by name
    readonly property var tiles: {
        const key = p => p.name.toLowerCase() + "|" + p.steps.join(",")
        const pre = Svc.Timers.presets.map(p => ({ name: p.name, steps: p.steps, preset: true }))
        const seen = pre.map(key)
        const rec = Svc.Timers.recent.filter(r => !seen.includes(key(r))).slice(0, 4)
                                     .map(r => ({ name: r.name, steps: r.steps, preset: false }))
        const all = pre.concat(rec)
        if (!q || parsed) return all
        const needle = q.toLowerCase()
        return all.filter(x => title(x).toLowerCase().includes(needle))
    }

    property int cursor: -1   // keyboard position in the tile grid, -1 = in the field
    onQueryChanged: cursor = -1
    onTilesChanged: if (cursor >= tiles.length) cursor = tiles.length - 1
    readonly property int  hot:     cursor >= 0 ? cursor : (q && !parsed && tiles.length ? 0 : -1)
    readonly property var  hotTile: hot >= 0 && hot < tiles.length ? tiles[hot] : null

    // What Enter would start: a tile, the typed duration, or (field empty, no
    // timer) the last used one. null shows the selected timer instead
    readonly property var  idleDraft: !q && !selected ? (Svc.Timers.recent[0] ?? Svc.Timers.presets[0] ?? null) : null
    readonly property var  draft:     hotTile ?? parsed ?? idleDraft
    readonly property bool timerShown: draft === null && selected !== null
    readonly property var  shown:      timerShown ? selected : null

    function isSaved(d) {
        return !!d && Svc.Timers.presets.some(p => p.name.toLowerCase() === (d.name || stepsLabel(d.steps)).toLowerCase()
                                                   && p.steps.join(",") === d.steps.join(","))
    }

    // ── ACTIONS ───────────────────────────────────────────────────────────────
    function startDraft(d) {
        if (!d) return
        const id = Svc.Timers.start(d.steps, d.name)
        if (id < 0) return
        root.selId  = id
        root.cursor = -1
        root.clearQuery()
    }
    function savePreset(d) { if (d) Svc.Timers.addPreset(d.name || stepsLabel(d.steps), d.steps) }
    // A removed preset or recent entry can come back for 5 s (Undo bubble, Ctrl+Z)
    property var removed: null   // { preset, name, steps, at }
    function removeTile(i) {
        const t = tiles[i]
        if (!t) return
        let at = -1
        if (t.preset) {
            at = Svc.Timers.presets.findIndex(p => p.name.toLowerCase() === t.name.toLowerCase())
            if (!Svc.Timers.removePreset(t.name)) return
        } else {
            at = Svc.Timers.removeRecent(t.name, t.steps)
            if (at < 0) return
        }
        root.removed = { preset: t.preset, name: t.name, steps: t.steps, at: at }
        undoTimer.restart()
    }
    function undoRemove() {
        const r = root.removed
        if (!r) return
        root.removed = null
        undoTimer.stop()
        if (!r.preset) { Svc.Timers.restoreRecent(r.name, r.steps, r.at); return }
        // addPreset appends: take the later ones off and add them back after it
        const later = Svc.Timers.presets.slice(Math.max(0, r.at))
        later.forEach(p => Svc.Timers.removePreset(p.name))
        Svc.Timers.addPreset(r.name, r.steps)
        later.forEach(p => Svc.Timers.addPreset(p.name, p.steps))
    }
    Timer {
        id: undoTimer
        interval: 5000
        onTriggered: root.removed = null
    }
    function restart(t) { Svc.Timers.cancel(t.id); startDraft(t) }
    function select(id) {
        root.selId  = id
        root.cursor = -1
        if (root.q) root.clearQuery()
    }
    function cycle(step) {
        if (!timers.length) return
        if (!timerShown) { select((selected ?? timers[0]).id); return }
        const i = timers.findIndex(t => t.id === selected.id)
        select(timers[(i + step + timers.length) % timers.length].id)
    }
    function moveCursor(to) {
        if (!tiles.length) return
        root.cursor = Math.max(0, Math.min(tiles.length - 1, to))
    }

    // ── KEYS ──────────────────────────────────────────────────────────────────
    // Sees every key of the search field first; true = handled
    function handleKey(e) {
        const enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter
        const t = root.shown
        const cols = grid.columns

        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_S) {
            savePreset(root.draft ?? t)
            return true
        }
        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Z && root.removed) {
            undoRemove()
            return true
        }
        switch (e.key) {
        case Qt.Key_Tab:     cycle(1);  return true
        case Qt.Key_Backtab: cycle(-1); return true
        case Qt.Key_Down:    moveCursor(cursor < 0 ? 0 : cursor + cols); return true
        case Qt.Key_Up:      if (cursor >= 0) root.cursor = cursor - cols < 0 ? -1 : cursor - cols; return true
        }
        if (cursor >= 0) {
            switch (e.key) {
            case Qt.Key_Left:   moveCursor(cursor - 1); return true
            case Qt.Key_Right:  moveCursor(cursor + 1); return true
            case Qt.Key_Escape: root.cursor = -1;       return true
            case Qt.Key_Delete: removeTile(cursor);     return true
            }
        }
        if (enter) {
            if (root.draft)  startDraft(root.draft)
            else if (t)      t.done ? Svc.Timers.dismiss(t.id) : Svc.Timers.toggle(t.id)
            return true
        }
        if (!q && t) {
            switch (e.key) {
            case Qt.Key_Plus:
            case Qt.Key_Equal:  Svc.Timers.addTime(t.id, 60); return true
            case Qt.Key_Delete: Svc.Timers.cancel(t.id);      return true
            }
        }
        return false
    }

    readonly property var hints: {
        const t = root.shown
        if (cursor >= 0)
            return [["Enter", "start"], hotTile?.preset ? ["Del", "remove preset"] : ["Ctrl+S", "save as preset"],
                    ["↑ ↓ ← →", "move"], ["Esc", "back"]]
        if (t) {
            const h = [["Enter", t.done ? "dismiss" : t.paused ? "resume" : "pause"], ["Del", "cancel"],
                       ["Type", "start another"]]
            if (timers.length > 1) h.unshift(["Tab", "next timer"])
            return h
        }
        if (parsed) {
            const h = [["Enter", "start"], ["Ctrl+S", "save as preset"]]
            if (timers.length) h.push(["Tab", "running timers"])
            return h
        }
        if (hotTile) return [["Enter", "start " + title(hotTile)], ["↓", "pick another"]]
        const h = [["5m · 90s · 1h30", "type a time"], ["4m tea", "with a name"], ["25m 5m 25m", "a sequence"]]
        if (draft) h.unshift(["Enter", "start last used"])
        return h
    }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: Theme.gapCard

        // ── RING PANEL ────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            implicitHeight:   panelRow.implicitHeight + 32
            color:  Theme.bgItem
            radius: Theme.radiusInner

            RowLayout {
                id: panelRow
                anchors { fill: parent; margins: 16 }
                spacing: 22

                Item {
                    id: ring
                    implicitWidth:  176
                    implicitHeight: 176

                    readonly property var  t:    root.shown
                    readonly property bool done: !!t && t.done
                    readonly property color tint: !t ? Theme.accent
                                                : t.done ? Theme.accent
                                                : t.paused ? Theme.fgMuted
                                                : root.last10(t) ? Theme.accentRed : Theme.accent

                    // Done: a ring that keeps rippling outwards (1.4 s, OutCubic)
                    Rectangle {
                        readonly property real e: 1 - Math.pow(1 - root.phase(1400), 3)
                        visible: ring.done
                        anchors.centerIn: parent
                        width: 160; height: 160
                        radius: width / 2
                        color:  "transparent"
                        border.color: Theme.accent
                        border.width: 6 - 5 * e
                        opacity: 0.6 * (1 - e)
                        scale:   1 + 0.18 * e
                    }

                    TimerRing {
                        anchors.centerIn: parent
                        size:      166
                        thickness: 6
                        steps:     ring.t ? ring.t.steps : root.draft ? root.draft.steps : []
                        step:      ring.t ? ring.t.step : -1
                        frac:      ring.t ? root.frac(ring.t) : 1
                        tint:      ring.tint
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 6

                        // Rings like a bell: a wiggle in the first 40 % of each 1.4 s
                        Text {
                            visible: ring.done
                            anchors.horizontalCenter: parent.horizontalCenter
                            text:           "󰂞"
                            font.family:    Theme.iconFont
                            font.pixelSize: 26
                            color:          Theme.accent
                            rotation: {
                                const p = root.phase(1400)
                                const k = [[0, 0], [0.08, 16], [0.16, -14], [0.24, 10], [0.32, -6], [0.40, 0]]
                                for (let i = 1; i < k.length; i++)
                                    if (p < k[i][0])
                                        return k[i - 1][1] + (k[i][1] - k[i - 1][1]) * (p - k[i - 1][0]) / (k[i][0] - k[i - 1][0])
                                return 0
                            }
                        }
                        Text {
                            id: bigDigits
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: {
                                const t = ring.t
                                if (t) return t.done ? "+" + Svc.Timers.fmt(root.overSec(t)) : Svc.Timers.fmt(root.remSec(t))
                                return root.draft ? Svc.Timers.fmt(root.draft.steps[0]) : "0:00"
                            }
                            font.family:    Theme.textFont
                            // 46 px fits m:ss / mm:ss; longer formats shrink to the
                            // ring's inner width (154 px) less a margin
                            font.pixelSize: Math.min(46, Math.floor(46 * 128 / Math.max(1, bigMetrics.advanceWidth)))
                            font.weight:    Font.Light
                            font.features:  { "tnum": 1 }
                            TextMetrics {
                                id: bigMetrics
                                text:           bigDigits.text
                                font.family:    Theme.textFont
                                font.pixelSize: 46
                                font.weight:    Font.Light
                                font.features:  { "tnum": 1 }
                            }
                            color: ring.t && root.last10(ring.t) ? Theme.accentRed : Theme.fgMain
                            // Paused: breathes down to 40 % every 1.6 s
                            opacity: ring.t && ring.t.paused ? 0.7 + 0.3 * Math.cos(2 * Math.PI * root.phase(1600)) : 1
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.min(implicitWidth, 140)
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: {
                                const t = ring.t
                                if (t) return t.done ? "Time's up" : t.paused ? "Paused" : "of " + Svc.Timers.fmt(t.total)
                                const d = root.draft
                                if (!d) return root.q ? "No match" : "Type a time"
                                if (d === root.idleDraft) return "Last used"
                                return [d.steps.length > 1 ? root.stepsLabel(d.steps) : root.durLabel(d.steps[0]), d.name]
                                       .filter(x => x).join(" · ")
                            }
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            color:          Theme.fgMuted
                            opacity:        0.75
                        }
                    }
                }

                // ── SIDE ──────────────────────────────────────────────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Theme.gapCard

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: {
                            const t = root.shown ?? root.draft
                            if (!t) return "New timer"
                            const name = t.name || "Timer"
                            if (t.steps.length > 1)
                                return name + " · " + (root.shown ? "step " + (t.step + 1) + " of " + t.steps.length
                                                                  : root.stepsLabel(t.steps))
                            return name + " · " + root.durLabel(root.shown ? t.total : t.steps[0])
                        }
                        font.family:    Theme.textFont
                        font.pixelSize: 16
                        font.weight:    Font.DemiBold
                        color:          Theme.fgMain
                    }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: {
                            const t = root.shown
                            if (t) return t.done   ? "Ended at " + root.clock(t.doneAt)
                                        : t.paused ? "Paused · " + Svc.Timers.fmt(root.remSec(t)) + " left"
                                                   : "Ends at " + root.clock(t.endsAt)
                            const d = root.draft
                            if (!d) return "Type a time, or pick a preset below"
                            return "Ends at " + root.clock(Date.now() + d.steps.reduce((a, b) => a + b, 0) * 1000)
                        }
                        font.family:    Theme.textFont
                        font.pixelSize: 13
                        color:          Theme.fgMuted
                    }

                    // A timer: pause / resume or dismiss, then +1 min and cancel / restart
                    ActionButton {
                        visible: !!root.shown
                        primary: true
                        icon: !root.shown ? "" : root.shown.done ? "󰄬" : root.shown.paused ? "󰐊" : "󰏤"
                        text: !root.shown ? "" : root.shown.done ? "Dismiss" : root.shown.paused ? "Resume" : "Pause"
                        onClicked: root.shown.done ? Svc.Timers.dismiss(root.shown.id) : Svc.Timers.toggle(root.shown.id)
                    }
                    RowLayout {
                        visible: !!root.shown
                        spacing: Theme.gapCard
                        ActionButton {
                            small: true
                            text:  "+1 min"
                            onClicked: Svc.Timers.addTime(root.shown.id, 60)
                        }
                        ActionButton {
                            small: true
                            icon:  root.shown?.done ? "󰑙" : "󰅖"
                            text:  root.shown?.done ? "Restart" : "Cancel"
                            onClicked: root.shown.done ? root.restart(root.shown) : Svc.Timers.cancel(root.shown.id)
                        }
                    }

                    // A draft: start it, save it as a preset (or remove the preset)
                    ActionButton {
                        visible: !root.shown && !!root.draft
                        primary: true
                        icon: "󰐊"
                        text: root.draft ? "Start " + root.stepsLabel(root.draft.steps) : ""
                        onClicked: root.startDraft(root.draft)
                    }
                    ActionButton {
                        readonly property bool removes: !!root.hotTile && root.hotTile.preset && root.draft === root.hotTile
                        visible: !root.shown && !!root.draft && root.draft !== root.idleDraft
                        enabled: removes || !root.isSaved(root.draft)
                        small: true
                        icon: removes ? "󰆴" : "󰆓"
                        text: removes ? "Remove preset" : enabled ? "Save as preset" : "Saved as preset"
                        onClicked: removes ? root.removeTile(root.hot) : root.savePreset(root.draft)
                    }
                }

                // The other running timers
                SatelliteRail {
                    id: rail
                    visible: rail.others.length > 0
                    Layout.fillHeight: true
                    view: root
                }
            }
        }

        PresetGrid {
            id: grid
            visible: root.tiles.length > 0
            Layout.fillWidth: true
            view: root
        }

        // ── KEY HINTS ─────────────────────────────────────────────────────────
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 14

            Repeater {
                model: root.hints
                delegate: KeyHint { keys: modelData[0]; label: modelData[1] }
            }
        }
    }

    // ── UNDO BUBBLE ───────────────────────────────────────────────────────────
    // Over the key hints for 5 s after a preset is removed
    Rectangle {
        id: undoBubble
        readonly property bool shown: root.removed !== null
        property string label: ""
        onShownChanged: if (shown) label = root.removed.preset ? "Removed preset " + root.removed.name
                                                               : "Removed " + root.title(root.removed)

        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        implicitWidth:  undoRow.implicitWidth + 2 * Theme.padCard
        implicitHeight: Theme.itemH
        radius:       height / 2
        color:        Theme.bgCard
        border.width: 1
        border.color: Theme.outline
        visible: opacity > 0
        opacity: shown ? 1 : 0
        scale:   shown ? 1 : 0.92
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
        Behavior on scale   { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

        Row {
            id: undoRow
            anchors.centerIn: parent
            spacing: Theme.gapCard

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text:           undoBubble.label
                font.family:    Theme.textFont
                font.pixelSize: 13
                color:          Theme.fgMain
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth:  undoText.implicitWidth + 20
                implicitHeight: Theme.itemH - 12
                radius:  height / 2
                color:   undoMouse.containsMouse ? Colors.hoverPillStrong : Colors.hoverPill
                Text {
                    id: undoText
                    anchors.centerIn: parent
                    text:           "Undo"
                    font.family:    Theme.textFont
                    font.pixelSize: 13
                    font.weight:    Font.DemiBold
                    color:          Theme.accent
                }
                MouseArea {
                    id: undoMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked:    root.undoRemove()
                }
            }
        }
    }
}
