import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../../../theme.js" as Theme
import "../../../../services" as Svc
import "../../../../components" as Lib
import "../../../../utils"

// AlarmView — Spotlight's alarm mode, in the timer and stopwatch views' style:
// a 24-hour dial with the alarm's spot and an arc from now to it, the time,
// day chips (none = once) and the actions beside it, the alarm list with
// switches below. Typing "7:30 mon-fri wake up" previews a new alarm, Enter
// sets it. Svc.Timers keeps the alarms; this only reads and calls it.

Item {
    id: root

    property string query: ""   // the search field's text in this mode

    signal clearQuery()         // an alarm was set: the field empties

    implicitHeight: col.implicitHeight

    // ── CLOCK ─────────────────────────────────────────────────────────────────
    // 1 Hz while shown for "in 8 h 12 min" and the dial; the ringing ripple
    // steps on the shared Motion clock, only while an alarm rings
    property real nowMs: Date.now()
    Timer {
        running:  root.visible
        interval: 1000
        repeat:   true
        triggeredOnStart: true
        onTriggered: root.nowMs = Date.now()
    }
    readonly property bool animating: visible && Svc.Timers.firingAlarms.length > 0
    property bool _held: false
    function _syncHold() {
        if (animating === _held) return
        _held = animating
        _held ? Motion.acquire() : Motion.release()
    }
    onAnimatingChanged:      _syncHold()
    Component.onCompleted:   _syncHold()
    Component.onDestruction: if (_held) Motion.release()
    property real fastMs: Date.now()
    Connections {
        target:  Motion
        enabled: root._held
        function onTick() { root.fastMs = Date.now() }
    }
    function phase(ms) { return (fastMs % ms) / ms }

    // ── SELECTION ─────────────────────────────────────────────────────────────
    readonly property var alarms: Svc.Timers.alarms
    property int selId: -1
    readonly property var selected: alarms.find(a => a.id === selId)
                                    ?? Svc.Timers.firingAlarms[0] ?? Svc.Timers.nextAlarm ?? alarms[0] ?? null

    readonly property string q:      query.trim()
    readonly property var    parsed: q ? Svc.Timers.parseAlarm(q) : null
    // Day chips clicked on a draft win over the typed days until the text changes
    property var dayOverride: null
    onQueryChanged: { dayOverride = null; cursor = -1 }
    readonly property var draft: parsed ? Object.assign({}, parsed, { days: dayOverride ?? parsed.days }) : null
    readonly property var shown: draft ? null : selected   // an existing alarm on the panel

    property int cursor: -1   // keyboard position in the list, -1 = in the field
    onAlarmsChanged: if (cursor >= alarms.length) cursor = alarms.length - 1

    function dueOf(a) { return Svc.Timers.alarmDue(a) }
    function draftDue(d) { return Svc.Timers.nextOccurrence(d.hour, d.minute, d.days, nowMs) }

    // ── ACTIONS ───────────────────────────────────────────────────────────────
    function setDraft() {
        const d = root.draft
        if (!d) return
        const id = Svc.Timers.addAlarm(d.hour, d.minute, d.days, d.name)
        if (id < 0) return
        root.selId = id
        root.clearQuery()
    }
    function toggleDay(day) {
        const base = root.draft ? root.draft.days : root.shown ? root.shown.days : null
        if (!base) return
        const days = base.includes(day) ? base.filter(x => x !== day) : base.concat([day])
        if (root.draft) root.dayOverride = days.sort()
        else Svc.Timers.setAlarmDays(root.shown.id, days)
    }
    function mainAction(a) {
        if (a.firing)               Svc.Timers.stopAlarm(a.id)
        else if (a.snoozeUntil > 0) Svc.Timers.stopAlarm(a.id)
        else                        Svc.Timers.toggleAlarm(a.id)
    }
    function select(id) {
        root.selId  = id
        root.cursor = alarms.findIndex(a => a.id === id)
    }
    function moveCursor(to) {
        if (!alarms.length) return
        root.cursor = Math.max(0, Math.min(alarms.length - 1, to))
        root.selId  = alarms[root.cursor].id
    }
    function cycle(step) {
        if (!alarms.length) return
        const i = Math.max(0, alarms.findIndex(a => a.id === selected?.id))
        moveCursor((i + step + alarms.length) % alarms.length)
    }

    // A removed alarm can come back for 5 s (Undo bubble, Ctrl+Z)
    property var removed: null
    function remove(a) {
        const r = Svc.Timers.removeAlarm(a.id)
        if (!r) return
        root.removed = r
        undoTimer.restart()
    }
    function undoRemove() {
        if (!root.removed) return
        Svc.Timers.restoreAlarm(root.removed)
        root.selId   = root.removed.id
        root.removed = null
        undoTimer.stop()
    }
    Timer { id: undoTimer; interval: 5000; onTriggered: root.removed = null }

    // ── KEYS ──────────────────────────────────────────────────────────────────
    // Sees every key of the search field first; true = handled
    function handleKey(e) {
        const enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter
        const ctrl  = e.modifiers & Qt.ControlModifier
        const a = root.shown

        if (ctrl && e.key === Qt.Key_Z && root.removed) { undoRemove(); return true }
        switch (e.key) {
        case Qt.Key_Tab:     cycle(1);  return true
        case Qt.Key_Backtab: cycle(-1); return true
        case Qt.Key_Down:    moveCursor(cursor + 1); return true
        case Qt.Key_Up:      if (cursor >= 0) { if (cursor === 0) root.cursor = -1; else moveCursor(cursor - 1) } return true
        }
        if (enter) {
            if (root.draft) setDraft()
            else if (a && (!q || cursor >= 0)) mainAction(a)
            return true
        }
        // Delete and Space act only on a row picked in the list, so they never
        // hit an alarm the panel merely fell back to
        if (!a || cursor < 0) return false
        switch (e.key) {
        case Qt.Key_Escape: root.cursor = -1; return true
        case Qt.Key_Delete: remove(a);        return true
        case Qt.Key_Space:  mainAction(a);    return true
        }
        return false
    }

    readonly property var hints: {
        const a = root.shown
        if (root.draft) {
            const h = [["Enter", "set alarm"], ["mon-fri · weekends · daily", "repeat"]]
            if (alarms.length) h.push(["↓", "alarms"])
            return h
        }
        if (a && a.firing) return [["Enter", "stop"], ["Esc", "hide, keeps ringing"]]
        if (a && cursor >= 0)
            return [["Enter / Space", a.snoozeUntil > 0 ? "stop snooze" : a.enabled ? "turn off" : "turn on"],
                    ["Del", "delete"], ["↑ ↓", "move"], ["Esc", "back"]]
        const h = [["7:30", "type a time"], ["6:45 mon-fri", "on days"], ["8 wake up", "with a name"]]
        if (alarms.length) h.push(["↓", "alarms"])
        return h
    }

    // ── PIECES ────────────────────────────────────────────────────────────────
    // Monday first, as the calendar
    readonly property var weekOrder: [1, 2, 3, 4, 5, 6, 0]

    component DayChip: Rectangle {
        id: chip
        required property int day
        property bool on: false
        Layout.fillWidth: true
        implicitHeight:   30
        radius:           height / 2
        color: on ? Theme.accent : chipMouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill
        Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutQuad } }
        Text {
            anchors.centerIn: parent
            text:           Svc.Timers.dayNames[chip.day].slice(0, 2)
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.weight:    Font.DemiBold
            color:          chip.on ? Theme.fgOnAccent : Theme.fgMuted
        }
        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    root.toggleDay(chip.day)
        }
    }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: Theme.gapCard

        // ── DIAL PANEL ────────────────────────────────────────────────────────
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
                    id: dial
                    implicitWidth:  176
                    implicitHeight: 176

                    readonly property real c: 88
                    readonly property real r: 82
                    readonly property var  item: root.draft ?? root.shown
                    readonly property bool firing: !!root.shown && root.shown.firing
                    readonly property bool off:    !!root.shown && !root.shown.enabled
                    readonly property real due:    root.draft ? root.draftDue(root.draft) : root.shown ? root.dueOf(root.shown) : 0
                    readonly property color tint:  off ? Theme.fgMuted : Theme.accent
                    function dayFrac(ms) { const d = new Date(ms); return (d.getHours() * 60 + d.getMinutes() + d.getSeconds() / 60) / 1440 }
                    readonly property real nowFrac:   dayFrac(root.nowMs)
                    readonly property real alarmFrac: item ? (item.hour * 60 + item.minute) / 1440 : 0

                    // Ringing: a ring that keeps rippling outwards, as the timer's
                    Rectangle {
                        readonly property real e: 1 - Math.pow(1 - root.phase(1400), 3)
                        visible: dial.firing
                        anchors.centerIn: parent
                        width: 160; height: 160
                        radius: width / 2
                        color:  "transparent"
                        border.color: Theme.accent
                        border.width: 6 - 5 * e
                        opacity: 0.6 * (1 - e)
                        scale:   1 + 0.18 * e
                    }

                    // 24 hour ticks, every sixth longer and brighter
                    Repeater {
                        model: 24
                        Rectangle {
                            id: tick
                            required property int index
                            readonly property bool major: index % 6 === 0
                            width:  major ? 2 : 1.5
                            height: major ? 9 : 5
                            x: dial.c - width / 2
                            y: dial.c - 74
                            antialiasing: true
                            color: Qt.alpha(Theme.fgMain, major ? 0.5 : 0.22)
                            transform: Rotation { origin.x: tick.width / 2; origin.y: 74; angle: tick.index * 15 }
                        }
                    }

                    // The track, then the arc from now to the ring when it's within a day
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            fillColor:   "transparent"
                            strokeColor: Qt.alpha(dial.tint, 0.18)
                            strokeWidth: 6
                            PathAngleArc { centerX: dial.c; centerY: dial.c; radiusX: dial.r; radiusY: dial.r; startAngle: 0; sweepAngle: 360 }
                        }
                    }
                    Shape {
                        anchors.fill: parent
                        visible: !!dial.item && !dial.firing && dial.due > 0 && dial.due - root.nowMs < 86400000
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            fillColor:   "transparent"
                            strokeColor: dial.tint
                            strokeWidth: 6
                            capStyle:    ShapePath.RoundCap
                            PathAngleArc {
                                centerX: dial.c; centerY: dial.c
                                radiusX: dial.r; radiusY: dial.r
                                startAngle: -90 + 360 * dial.nowFrac
                                sweepAngle: 360 * Math.max(0.002, Math.min(1, (dial.due - root.nowMs) / 86400000))
                            }
                        }
                    }
                    // Now: a small hollow dot; the alarm: a filled one
                    Rectangle {
                        readonly property real a: dial.nowFrac * 2 * Math.PI
                        width: 10; height: 10; radius: 5
                        color: Theme.bgItem
                        border.width: 2
                        border.color: Theme.fgMuted
                        x: dial.c + dial.r * Math.sin(a) - 5
                        y: dial.c - dial.r * Math.cos(a) - 5
                    }
                    Rectangle {
                        readonly property real a: dial.alarmFrac * 2 * Math.PI
                        visible: !!dial.item
                        width: 14; height: 14; radius: 7
                        color: dial.tint
                        x: dial.c + dial.r * Math.sin(a) - 7
                        y: dial.c - dial.r * Math.cos(a) - 7
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 6

                        // Rings like a bell: a wiggle in the first 40 % of each 1.4 s
                        Text {
                            visible: dial.firing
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
                            anchors.horizontalCenter: parent.horizontalCenter
                            text:           dial.item ? Svc.Timers.fmtClock(dial.item.hour, dial.item.minute) : "--:--"
                            font.family:    Theme.textFont
                            font.pixelSize: 46
                            font.weight:    Font.Light
                            font.features:  { "tnum": 1 }
                            color:          dial.off ? Theme.fgMuted : Theme.fgMain
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.min(implicitWidth, 140)
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: {
                                if (!dial.item) return root.q ? "No time" : "Type a time"
                                if (dial.firing) return "Ringing"
                                if (dial.off)    return "Off"
                                return Svc.Timers.untilLabel(dial.due - root.nowMs)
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
                            const a = dial.item
                            if (!a) return "New alarm"
                            return (a.name || "Alarm") + " · " + Svc.Timers.daysLabel(a.days)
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
                            const a = root.shown
                            const fmtAt = ms => Qt.locale("en_GB").toString(new Date(ms), "ddd HH:mm")
                            if (root.draft) return "Rings " + fmtAt(dial.due)
                            if (!a) return "Type a time, e.g. 7:30 or 6:45 mon-fri"
                            if (a.firing) return "Rang at " + Qt.locale("en_GB").toString(new Date(a.firedAt), "HH:mm")
                            if (a.snoozeUntil > 0) return "Snoozed until " + Qt.locale("en_GB").toString(new Date(a.snoozeUntil), "HH:mm")
                            if (!a.enabled) return "Off · Enter turns it on"
                            return "Rings " + fmtAt(dial.due)
                        }
                        font.family:    Theme.textFont
                        font.pixelSize: 13
                        color:          Theme.fgMuted
                    }

                    // Days: none picked = once
                    RowLayout {
                        visible: !!dial.item
                        Layout.fillWidth: true
                        spacing: 4
                        Repeater {
                            model: root.weekOrder
                            delegate: DayChip {
                                required property int modelData
                                day: modelData
                                on:  !!dial.item && dial.item.days.includes(modelData)
                            }
                        }
                    }

                    // A draft: set it
                    ActionButton {
                        visible: !!root.draft
                        primary: true
                        icon: "󰀠"
                        text: root.draft ? "Set alarm " + Svc.Timers.fmtClock(root.draft.hour, root.draft.minute) : ""
                        onClicked: root.setDraft()
                    }

                    // An alarm: stop / turn on or off, then snooze or delete
                    ActionButton {
                        visible: !!root.shown
                        primary: true
                        icon: !root.shown ? "" : root.shown.firing || root.shown.snoozeUntil > 0 ? "󰄬"
                            : root.shown.enabled ? "󰂛" : "󰂚"
                        text: !root.shown ? "" : root.shown.firing ? "Stop" : root.shown.snoozeUntil > 0 ? "Stop snooze"
                            : root.shown.enabled ? "Turn off" : "Turn on"
                        onClicked: root.mainAction(root.shown)
                    }
                    RowLayout {
                        visible: !!root.shown
                        spacing: Theme.gapCard
                        ActionButton {
                            visible: !!root.shown && root.shown.firing
                            small: true
                            text:  "Snooze 5 min"
                            onClicked: Svc.Timers.snoozeAlarm(root.shown.id, 5)
                        }
                        ActionButton {
                            visible: !!root.shown && root.shown.firing
                            small: true
                            text:  "10 min"
                            onClicked: Svc.Timers.snoozeAlarm(root.shown.id, 10)
                        }
                        ActionButton {
                            visible: !!root.shown && !root.shown.firing
                            small: true
                            icon:  "󰆴"
                            text:  "Delete"
                            onClicked: root.remove(root.shown)
                        }
                    }
                }
            }
        }

        // ── ALARM LIST ────────────────────────────────────────────────────────
        ListView {
            id: list
            visible: root.alarms.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 5 * Theme.btnH + 4 * spacing)
            clip:    true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model:   root.alarms
            currentIndex: root.cursor
            onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property var  a:   modelData
                readonly property bool sel: root.shown?.id === a.id

                width:  ListView.view.width
                height: Theme.btnH
                radius: Theme.radiusInner
                color:  sel ? Theme.bgItemHover : rowMouse.containsMouse ? Theme.bgItem : Qt.alpha(Theme.bgItem, 0.5)
                Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutQuad } }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked:    { root.select(row.a.id); if (root.q) root.clearQuery() }
                }

                Text {
                    id: rowTime
                    anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                    text:           Svc.Timers.fmtClock(row.a.hour, row.a.minute)
                    font.family:    Theme.textFont
                    font.pixelSize: 22
                    font.weight:    Font.Light
                    font.features:  { "tnum": 1 }
                    color:          row.a.enabled ? Theme.fgMain : Theme.fgMuted
                }
                Column {
                    anchors { left: rowTime.right; leftMargin: 16; right: rowGlyph.left; rightMargin: 12
                              verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text:           row.a.name || "Alarm"
                        font.family:    Theme.textFont
                        font.pixelSize: 14
                        font.weight:    Font.DemiBold
                        color:          row.a.enabled ? Theme.fgMain : Theme.fgMuted
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: Svc.Timers.daysLabel(row.a.days)
                              + (row.a.firing ? " · ringing"
                                 : row.a.snoozeUntil > 0 ? " · snoozed"
                                 : row.a.enabled ? " · " + Svc.Timers.untilLabel(root.dueOf(row.a) - root.nowMs) : "")
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        color:          Theme.fgMuted
                    }
                }
                Text {
                    id: rowGlyph
                    anchors { right: rowToggle.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text:           row.a.firing ? "󰂞" : row.a.snoozeUntil > 0 ? "󰒲" : ""
                    font.family:    Theme.iconFont
                    font.pixelSize: 16
                    color:          Theme.accent
                }
                Lib.Toggle {
                    id: rowToggle
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    checked:   row.a.enabled
                    onToggled: Svc.Timers.toggleAlarm(row.a.id)
                }
            }
        }

        // ── KEY HINTS ─────────────────────────────────────────────────────────
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 14

            Repeater {
                model: root.hints
                delegate: KeyHint { required property var modelData; keys: modelData[0]; label: modelData[1] }
            }
        }
    }

    // ── UNDO BUBBLE ───────────────────────────────────────────────────────────
    // Over the key hints for 5 s after an alarm is deleted
    Rectangle {
        id: undoBubble
        readonly property bool shown: root.removed !== null
        property string label: ""
        onShownChanged: if (shown) label = "Deleted alarm " + Svc.Timers.fmtClock(root.removed.hour, root.removed.minute)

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
