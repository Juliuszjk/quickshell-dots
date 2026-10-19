import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme

// CalendarGrid — 7-column month grid used inside CalendarWeatherCard.
// Renders day-of-week headers (M T W T F S S) followed by day number cells.
// Today's cell gets an accent-coloured highlight; the selected day gets a border.
// Supports arrow-key navigation (Left/Right: day, Up/Down: week).

FocusScope {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property var misc: ({
        daysOfWeek: ["M","T","W","T","F","S","S"]
    })

    // ── STATE ─────────────────────────────────────────────────────────────────
    property date viewMonth:    new Date()
    property date selectedDate: new Date()
    property var  cells:        []
    property var  events:       []

    implicitWidth:  grid.implicitWidth
    implicitHeight: grid.implicitHeight

    focus: true
    activeFocusOnTab: true

    // ── HELPERS ───────────────────────────────────────────────────────────────
    function _normalizeDate(d) {
        const out = new Date(d)
        out.setHours(12, 0, 0, 0)
        return out
    }

    function _sameDay(a, b) {
        return a.getFullYear() === b.getFullYear()
            && a.getMonth()    === b.getMonth()
            && a.getDate()     === b.getDate()
    }

    function _realToday() {
        return _normalizeDate(new Date())
    }

    function resetToToday() {
        const today = _realToday()
        viewMonth    = new Date(today.getFullYear(), today.getMonth(), 1)
        selectedDate = today
        rebuild()
    }

    function moveSelection(deltaDays) {
        const next = _normalizeDate(selectedDate)
        next.setDate(next.getDate() + deltaDays)
        selectedDate = next
        if (next.getMonth() !== viewMonth.getMonth()
            || next.getFullYear() !== viewMonth.getFullYear()) {
            viewMonth = new Date(next.getFullYear(), next.getMonth(), 1)
        }
        rebuild()
    }

    // ── BUILDER ───────────────────────────────────────────────────────────────
    function rebuild() {
        const y          = viewMonth.getFullYear()
        const m          = viewMonth.getMonth()
        const today      = _realToday()
        const first      = (new Date(y, m, 1).getDay() + 6) % 7
        const days       = new Date(y, m + 1, 0).getDate()

        let out = root.misc.daysOfWeek.map(h => ({
            kind: "head", t: h, dayNum: 0,
            today: false, selected: false, hasEvts: false
        }))
        for (let i = 0; i < first; i++) {
            out.push({ kind: "blank", t: "", dayNum: 0,
                       today: false, selected: false, hasEvts: false })
        }

        for (let i = 1; i <= days; i++) {
            const cellDate = _normalizeDate(new Date(y, m, i))
            const dStr     = y + "-" + String(m + 1).padStart(2, "0") + "-"
                             + String(i).padStart(2, "0")
            const has      = root.events && root.events.some(function(e) {
                return e.startDate === dStr
            })
            out.push({
                kind: "day", t: String(i), dayNum: i,
                today:    _sameDay(cellDate, today),
                selected: _sameDay(cellDate, selectedDate),
                hasEvts:  has
            })
        }

        root.cells = out
    }

    Component.onCompleted: resetToToday()
    onViewMonthChanged:    rebuild()
    onSelectedDateChanged: rebuild()
    onEventsChanged:       rebuild()

    // ── KEYBOARD / HOVER FOCUS ────────────────────────────────────────────────
    Keys.onPressed: function(event) {
        switch (event.key) {
            case Qt.Key_Left:
                moveSelection(-1)
                event.accepted = true
                break
            case Qt.Key_Right:
                moveSelection(1)
                event.accepted = true
                break
            case Qt.Key_Up:
                moveSelection(-7)
                event.accepted = true
                break
            case Qt.Key_Down:
                moveSelection(7)
                event.accepted = true
                break
        }
    }

    HoverHandler {
        id: gridHover
        onHoveredChanged: if (hovered) root.forceActiveFocus()
    }

    TapHandler {
        // Claim taps on blank grid area so focus stays on the calendar
        onTapped: root.forceActiveFocus()
    }

    // ── GRID ──────────────────────────────────────────────────────────────────
    GridLayout {
        id:            grid
        columns:       7
        rowSpacing:    6
        columnSpacing: 6

        Repeater {
            model: root.cells.length
            delegate: Item {
                Layout.preferredWidth:  24
                Layout.preferredHeight: 24
                property var cell: root.cells[index]

                // Selected-day ring (today fill is drawn underneath)
                Rectangle {
                    anchors.fill: parent
                    radius:  4
                    z:       -2
                    visible: cell.selected && cell.kind === "day"
                    color:   "transparent"
                    border.width: cell.today ? 0 : 2
                    border.color: Theme.accent
                }

                // Today highlight (rendered behind the number)
                Rectangle {
                    anchors.fill: parent
                    radius:  4
                    z:       -1
                    visible: cell.today && cell.kind === "day"
                    color:   Theme.accent
                }

                // Event dot
                Rectangle {
                    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                    anchors.bottomMargin: 3
                    width: 4; height: 4; radius: 2
                    visible: cell.hasEvts === true && cell.kind === "day"
                    color: cell.today ? Theme.textOnAccent : Theme.accent
                }

                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: cell.hasEvts ? -2 : 0
                    text:           cell.t
                    font.family:    Theme.textFont
                    font.pixelSize: 15
                    font.weight:    cell.kind === "head"  ? 300
                                  : (cell.today || cell.selected) ? 800
                                  :                               400
                    // Solid accent fill (today) → on-accent text; outline-only selection → primary text
                    color:          cell.kind === "head"  ? Qt.rgba(0.62, 0.66, 0.63, 0.8)
                                  : cell.today            ? Theme.textOnAccent
                                  : cell.selected         ? Theme.textPrimary
                                  :                         Qt.rgba(0.62, 0.66, 0.63, 0.9)
                }

                MouseArea {
                    anchors.fill: parent
                    enabled:      cell.kind === "day"
                    cursorShape:  Qt.PointingHandCursor
                    hoverEnabled: true
                    onEntered:    root.forceActiveFocus()
                    onClicked: {
                        const y = root.viewMonth.getFullYear()
                        const m = root.viewMonth.getMonth()
                        root.selectedDate = root._normalizeDate(new Date(y, m, cell.dayNum))
                        root.rebuild()
                    }
                }
            }
        }
    }
}
