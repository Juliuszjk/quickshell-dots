import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../utils"

// WeekView — the selected day's week as a timetable: Mon–Fri columns (Sat / Sun
// only when they hold something), own all-day events in a strip above, a time
// axis from 8 to 20 that widens to fit, and a now line on today.

Item {
    id: root

    required property var menu

    readonly property int axisW: 52
    readonly property int padR:  12
    readonly property int chipH: 24

    readonly property var days: {
        const ws = Dates.mondayOf(root.menu.selectedDate)
        const out = []
        for (let i = 0; i < 7; i++) {
            const d = Dates.moveDate(ws, i).dateStr
            const items = root.menu.itemsForDate(d)
            if (i < 5 || items.length > 0) out.push({ date: d, items: items })
        }
        return out
    }
    readonly property var  range:  root.menu.hourRange(root.days.map(d => d.items))
    readonly property real colW:   (width - axisW - padR) / Math.max(1, days.length)
    readonly property int  allDayRows: Math.max(1, ...root.days.map(d => d.items.filter(i => i.allDay).length))

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── DAY HEADERS ───────────────────────────────────────────────────────
        Item {
            Layout.fillWidth:       true
            Layout.preferredHeight: 38

            Repeater {
                model: root.days

                Item {
                    id: head
                    required property var modelData
                    required property int index
                    readonly property bool isToday: modelData.date === root.menu.todayStr
                    readonly property bool isSel:   modelData.date === root.menu.selectedDate

                    x: root.axisW + index * root.colW
                    width:  root.colW
                    height: parent.height

                    Row {
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text:           Qt.locale("en_GB").toString(Dates.parseDateStr(head.modelData.date), "ddd")
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            font.weight:    600
                            color:          Theme.fgMuted
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width:  Math.max(26, num.implicitWidth + 14)
                            height: 26
                            radius: 13
                            color:  head.isToday ? Theme.accent : "transparent"
                            border.width: head.isSel && !head.isToday ? 2 : 0
                            border.color: Theme.accent

                            Text {
                                id: num
                                anchors.centerIn: parent
                                text:           Dates.parseDateStr(head.modelData.date).getDate()
                                font.family:    Theme.textFont
                                font.pixelSize: 18
                                font.weight:    head.isToday ? 700 : 600
                                font.features:  { "tnum": 1 }
                                color:          head.isToday ? Theme.fgOnAccent : Theme.fgMain
                            }
                        }
                    }

                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler   { onTapped: root.menu.selectDay(head.modelData.date) }
                }
            }
        }

        // ── ALL-DAY STRIP ─────────────────────────────────────────────────────
        Item {
            Layout.fillWidth:       true
            Layout.preferredHeight: root.allDayRows * root.chipH + 6

            Text {
                width: root.axisW - 8
                y:     5
                horizontalAlignment: Text.AlignRight
                text:           "all day"
                font.family:    Theme.textFont
                font.pixelSize: 10
                color:          Theme.fgMuted
                opacity:        0.7
            }

            Repeater {
                model: root.days

                Column {
                    id: adCol
                    required property var modelData
                    required property int index

                    x: root.axisW + index * root.colW + 3
                    width: root.colW - 6
                    spacing: 2

                    Repeater {
                        model: adCol.modelData.items.filter(i => i.allDay)

                        Rectangle {
                            id: chip
                            required property var modelData
                            readonly property bool own: modelData.kind === "own"

                            width:  adCol.width
                            height: root.chipH - 2
                            radius: 8
                            color:  own ? Theme.accent : Qt.alpha(root.menu.colorOf(modelData), 0.09)
                            border.width: root.menu.selectedKey === modelData.key ? 2 : 0
                            border.color: Theme.fgMain

                            Text {
                                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                verticalAlignment: Text.AlignVCenter
                                text:           chip.modelData.title
                                elide:          Text.ElideRight
                                font.family:    Theme.textFont
                                font.pixelSize: 11
                                font.weight:    chip.own ? 700 : 500
                                color:          chip.own ? Theme.fgOnAccent : Theme.fgMuted
                            }

                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler   { onTapped: root.menu.openItem(chip.modelData) }
                        }
                    }
                }
            }

            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; rightMargin: root.padR }
                height: 1
                color:  Theme.outline
            }
        }

        // ── TIME GRID ─────────────────────────────────────────────────────────
        Item {
            id: grid
            Layout.fillWidth:  true
            Layout.fillHeight: true

            function yOf(minutes) {
                const from = root.range.from * 60, to = root.range.to * 60
                return 7 + (minutes - from) / (to - from) * (grid.height - 14)
            }

            Repeater {
                model: root.range.to - root.range.from + 1

                Item {
                    id: hourRow
                    required property int index
                    readonly property real lineY: grid.yOf((root.range.from + index) * 60)

                    Text {
                        width: root.axisW - 8
                        y:     hourRow.lineY - height / 2
                        horizontalAlignment: Text.AlignRight
                        text:           (root.range.from + hourRow.index) + ":00"
                        font.family:    Theme.textFont
                        font.pixelSize: 10
                        font.weight:    500
                        font.features:  { "tnum": 1 }
                        color:          Theme.fgMuted
                        opacity:        0.7
                    }
                    Rectangle {
                        x:      root.axisW
                        y:      hourRow.lineY
                        width:  grid.width - root.axisW - root.padR
                        height: 1
                        color:  Qt.alpha(Theme.border, 0.10)
                    }
                }
            }

            Repeater {
                model: root.days

                Item {
                    id: col
                    required property var modelData
                    required property int index
                    readonly property bool isToday: modelData.date === root.menu.todayStr

                    x: root.axisW + index * root.colW
                    width:  root.colW
                    height: grid.height

                    Rectangle {
                        anchors.fill: parent
                        color:   Qt.alpha(Theme.accent, 0.035)
                        visible: col.isToday
                    }
                    Rectangle {
                        width:  1
                        height: parent.height
                        color:  Theme.outline
                    }

                    Repeater {
                        model: root.menu.laneLayout(col.modelData.items.filter(i => !i.allDay))

                        TimeBlock {
                            required property var modelData
                            readonly property real slotW: (col.width - 6) / modelData.lanes
                            readonly property real yTop: grid.yOf(Math.max(modelData.item.s, root.range.from * 60))
                            readonly property real yBottom: grid.yOf(Math.min(modelData.item.e, root.range.to * 60))

                            item:   modelData.item
                            menu:   root.menu
                            x:      3 + modelData.lane * slotW
                            width:  slotW - (modelData.lanes > 1 ? 2 : 0)
                            y:      yTop + 1
                            height: Math.max(16, yBottom - yTop - 3)
                        }
                    }

                    NowLine {
                        visible: col.isToday && root.menu.nowMinutes >= root.range.from * 60
                                 && root.menu.nowMinutes <= root.range.to * 60
                        width:   parent.width
                        y:       grid.yOf(root.menu.nowMinutes) - 1
                    }
                }
            }
        }
    }
}
