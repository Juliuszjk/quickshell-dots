import QtQuick
import QtQuick.Layouts
import "../../utils"
import "../../theme.js" as Theme

// DayGrid — month grid: weekday headers (Monday first) and day cells with
// today fill, selection ring and event dots, on the Dashboard calendar tile.
// Controlled: the owner holds viewMonth / selectedDate ("yyyy-MM-dd"); the grid
// only emits dateClicked(dateStr) and moveSelection(days) for arrow keys.
// sixWeeks: true pads the grid to six rows (a changing height would move the drawer).

FocusScope {
    id: root

    property var    viewMonth:    new Date()
    property string selectedDate: Dates.todayStr()
    property var    hasEvents:    function(dateStr) { return false }
    property bool   sixWeeks:     false   // always 6 rows, so the height never changes

    signal dateClicked(string dateStr)
    signal moveSelection(int deltaDays)

    readonly property var _weekdays: ["M", "T", "W", "T", "F", "S", "S"]

    // ── SIZES ─────────────────────────────────────────────────────────────────
    // Overridable for a denser grid (Dashboard tile: 26 px rows, no row gap)
    property int rowHeight: 34
    property int cellSize:  30
    property int rowGap:    4

    implicitWidth:  grid.implicitWidth
    implicitHeight: grid.implicitHeight
    focus:            true
    activeFocusOnTab: true

    // Today follows midnight while the grid stays open
    property string _today: Dates.todayStr()
    Timer {
        interval: 60000
        running:  root.visible
        repeat:   true
        onTriggered: root._today = Dates.todayStr()
    }

    // ── KEYBOARD / FOCUS ──────────────────────────────────────────────────────
    Keys.onPressed: function(event) {
        const step = ({ [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -7, [Qt.Key_Down]: 7 })[event.key]
        if (step === undefined) return
        root.moveSelection(step)
        event.accepted = true
    }

    HoverHandler { onHoveredChanged: if (hovered) root.forceActiveFocus() }
    TapHandler   { onTapped: root.forceActiveFocus() }

    // ── GRID ──────────────────────────────────────────────────────────────────
    GridLayout {
        id: grid
        width:         root.width
        columns:       7
        rowSpacing:    root.rowGap
        columnSpacing: 0

        Repeater {
            model: root._weekdays
            delegate: Text {
                required property string modelData
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment:   Text.AlignVCenter
                text:           modelData
                font.family:    Theme.textFont
                font.pixelSize: 12
                font.weight:    400
                color:          Theme.fgMuted
                opacity:        0.7
            }
        }

        Repeater {
            model: root.sixWeeks ? 42 : Dates.firstWeekday(root.viewMonth) + Dates.daysInMonth(root.viewMonth)
            delegate: Item {
                id: cell
                required property int index

                readonly property int    dayNum:  index - Dates.firstWeekday(root.viewMonth) + 1
                readonly property bool   isDay:   dayNum > 0 && dayNum <= Dates.daysInMonth(root.viewMonth)
                readonly property string dateStr: isDay
                    ? Dates.cellDate(root.viewMonth.getFullYear(), root.viewMonth.getMonth(), dayNum)
                    : ""
                readonly property bool isToday: isDay && dateStr === root._today
                readonly property bool isSel:   isDay && dateStr === root.selectedDate
                readonly property bool hasEvts: isDay && root.hasEvents(dateStr)

                Layout.fillWidth:       true
                Layout.preferredHeight: root.rowHeight

                // Today fill, or a ring around the selected day
                Rectangle {
                    anchors.centerIn: parent
                    width:  root.cellSize
                    height: root.cellSize
                    radius: root.cellSize / 2
                    visible: cell.isToday || cell.isSel
                    color:   cell.isToday ? Theme.accent : "transparent"
                    border.width: cell.isSel && !cell.isToday ? 2 : 0
                    border.color: Theme.accent
                    Behavior on color { ColorAnimation { duration: 100 } }
                }

                Text {
                    anchors.centerIn: parent
                    visible: cell.isDay
                    text:    cell.dayNum
                    font.family:    Theme.textFont
                    font.pixelSize: 14
                    font.weight:    cell.isToday || cell.isSel ? 800 : 400
                    color: cell.isToday ? Theme.fgOnAccent : Theme.fgMain
                }

                // Event dot
                Rectangle {
                    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                    anchors.bottomMargin: 2
                    width: 4; height: 4; radius: 2
                    visible: cell.hasEvts
                    color:   cell.isToday ? Theme.fgOnAccent : Theme.accent
                }

                MouseArea {
                    anchors.fill: parent
                    enabled:      cell.isDay
                    cursorShape:  Qt.PointingHandCursor
                    hoverEnabled: true
                    onEntered:    root.forceActiveFocus()
                    onClicked: {
                        root.dateClicked(cell.dateStr)
                        root.forceActiveFocus()
                    }
                }
            }
        }
    }
}
