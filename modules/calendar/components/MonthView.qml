import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../utils"

// MonthView — month grid on the left (dots for own events, a faint class count
// per day, a "This week" summary) and the selected day's timeline on the right.

Item {
    id: root

    required property var menu

    readonly property var viewMonth: {
        const d = Dates.parseDateStr(root.menu.selectedDate)
        return new Date(d.getFullYear(), d.getMonth(), 1)
    }
    readonly property int firstOffset: Dates.firstWeekday(viewMonth)
    readonly property var weekdays: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

    // Counts for the selected day's week, by layer and class type
    readonly property var weekCounts: {
        const ws = Dates.mondayOf(root.menu.selectedDate)
        const c = { lecture: 0, classes: 0, lab: 0, other: 0, own: 0 }
        for (let i = 0; i < 7; i++)
            for (const it of root.menu.itemsForDate(Dates.moveDate(ws, i).dateStr))
                c[it.kind === "own" ? "own" : (it.type in c ? it.type : "other")]++
        return c
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ── MONTH GRID ────────────────────────────────────────────────────────
        ColumnLayout {
            Layout.preferredWidth: 322
            Layout.fillWidth:      false
            Layout.fillHeight:     true
            Layout.margins:        14
            spacing: 6

            GridLayout {
                Layout.fillWidth: true
                columns:       7
                rowSpacing:    0
                columnSpacing: 0

                Repeater {
                    model: root.weekdays
                    Text {
                        required property string modelData
                        Layout.fillWidth:       true
                        Layout.preferredHeight: 18
                        horizontalAlignment: Text.AlignHCenter
                        text:           modelData
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        color:          Theme.fgMuted
                        opacity:        0.7
                    }
                }

                Repeater {
                    model: 42

                    Item {
                        id: cell
                        required property int index

                        readonly property var    date:    new Date(root.viewMonth.getFullYear(), root.viewMonth.getMonth(), index - root.firstOffset + 1)
                        readonly property bool   inMonth: date.getMonth() === root.viewMonth.getMonth()
                        readonly property string dateStr: Dates.cellDate(date.getFullYear(), date.getMonth(), date.getDate())
                        readonly property bool   isToday: dateStr === root.menu.todayStr
                        readonly property bool   isSel:   dateStr === root.menu.selectedDate
                        readonly property var    items:   inMonth ? root.menu.itemsForDate(dateStr) : []
                        readonly property int    ownCnt:  items.filter(i => i.kind === "own").length
                        readonly property int    clsCnt:  items.length - ownCnt

                        Layout.fillWidth:       true
                        Layout.preferredHeight: 46

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y:      2
                            width:  38
                            height: 42
                            radius: 12
                            color: cell.isToday ? Theme.accent
                                 : cell.isSel   ? Theme.bgItem
                                 : cellHover.hovered ? Theme.subtleFillHover : "transparent"
                            border.width: cell.isSel && !cell.isToday ? 1 : 0
                            border.color: Theme.border
                            Behavior on color { ColorAnimation { duration: 100 } }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 5
                                text:           cell.date.getDate()
                                font.family:    Theme.textFont
                                font.pixelSize: 14
                                font.weight:    cell.isToday ? 700 : 400
                                font.features:  { "tnum": 1 }
                                color: cell.isToday ? Theme.fgOnAccent
                                     : cell.inMonth ? Theme.fgMain : Qt.alpha(Theme.fgMain, 0.3)
                            }

                            Row {
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 7 }
                                spacing: 2
                                Repeater {
                                    model: Math.min(3, cell.ownCnt)
                                    Rectangle {
                                        width: 5; height: 5; radius: 3
                                        color: cell.isToday ? Theme.fgOnAccent : Theme.accent
                                    }
                                }
                            }
                        }

                        Text {
                            anchors { top: parent.top; right: parent.right; topMargin: 2; rightMargin: 2 }
                            visible:        cell.clsCnt > 0
                            text:           cell.clsCnt
                            font.family:    Theme.textFont
                            font.pixelSize: 10
                            font.weight:    600
                            color:          Theme.fgMuted
                            opacity:        0.5
                        }

                        HoverHandler { id: cellHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler   { onTapped: root.menu.selectDay(cell.dateStr) }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            // ── THIS WEEK ─────────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: 1
                color: Theme.outline
            }
            ColumnLayout {
                Layout.fillWidth:   true
                Layout.leftMargin:  4
                Layout.topMargin:   4
                spacing: 6

                Text {
                    text:           "This week"
                    font.family:    Theme.textFont
                    font.pixelSize: 12
                    font.weight:    600
                    color:          Theme.fgMain
                }

                Repeater {
                    model: root.menu.showClasses && root.menu.usosOn
                        ? [{ t: "lecture", l: "Lecture" }, { t: "classes", l: "Classes" }, { t: "lab", l: "Lab" }]
                        : []

                    RowLayout {
                        required property var modelData
                        spacing: 8
                        Rectangle {
                            Layout.preferredWidth: 8; Layout.preferredHeight: 8; radius: 3
                            color: Colors.classColor(parent.modelData.t)
                        }
                        Text {
                            text:           root.weekCounts[parent.modelData.t] + " × " + parent.modelData.l
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            color:          Theme.fgMuted
                        }
                    }
                }

                RowLayout {
                    spacing: 8
                    Rectangle {
                        Layout.preferredWidth: 8; Layout.preferredHeight: 8; radius: 3
                        color: Theme.accent
                    }
                    Text {
                        text: root.weekCounts.own + (root.weekCounts.own === 1 ? " event" : " events")
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        color:          Theme.fgMuted
                    }
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight:     true
            color: Theme.outline
        }

        DayTimeline {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            menu: root.menu
        }
    }
}
