import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../utils"

// DayTimeline — the selected day in full (Month view's right side): date and
// class count, own all-day events as chips, then a timeline of detailed blocks.

Item {
    id: root

    required property var menu

    readonly property var items:    root.menu.itemsForDate(root.menu.selectedDate)
    readonly property var timed:    items.filter(i => !i.allDay)
    readonly property var allDay:   items.filter(i => i.allDay)
    readonly property int classCnt: items.filter(i => i.kind === "class").length
    readonly property var range:    root.menu.hourRange([items])
    readonly property int axisW:    50

    ColumnLayout {
        anchors { fill: parent; topMargin: 12; leftMargin: 8; rightMargin: 16; bottomMargin: 8 }
        spacing: 8

        RowLayout {
            Layout.leftMargin: root.axisW
            spacing: 10

            Text {
                Layout.alignment: Qt.AlignBaseline
                text: Qt.locale("en_GB").toString(Dates.parseDateStr(root.menu.selectedDate), "ddd d MMMM")
                font.family:    Theme.textFont
                font.pixelSize: 18
                font.weight:    700
                color:          Theme.fgMain
            }
            Text {
                Layout.alignment: Qt.AlignBaseline
                text: (root.menu.showClasses && root.menu.usosOn
                       ? (root.classCnt ? root.classCnt + (root.classCnt > 1 ? " classes" : " class") : "No classes")
                       : (root.items.length ? root.items.length + (root.items.length > 1 ? " events" : " event") : "No events"))
                    + (root.menu.selectedDate === root.menu.todayStr ? " · today" : "")
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
        }

        Flow {
            Layout.fillWidth:  true
            Layout.leftMargin: root.axisW
            visible: root.allDay.length > 0
            spacing: 6

            Repeater {
                model: root.allDay

                Rectangle {
                    id: chip
                    required property var modelData

                    width:  Math.min(chipLbl.implicitWidth + 20, 260)
                    height: 24
                    radius: 8
                    color:  Theme.accent
                    border.width: root.menu.selectedKey === modelData.key ? 2 : 0
                    border.color: Theme.fgMain

                    Text {
                        id: chipLbl
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: Text.AlignVCenter
                        text:           chip.modelData.title
                        elide:          Text.ElideRight
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.weight:    700
                        color:          Theme.fgOnAccent
                    }

                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler   { onTapped: root.menu.openItem(chip.modelData) }
                }
            }
        }

        // ── TIMELINE ──────────────────────────────────────────────────────────
        Item {
            id: line
            Layout.fillWidth:  true
            Layout.fillHeight: true

            function yOf(minutes) {
                const from = root.range.from * 60, to = root.range.to * 60
                return 7 + (minutes - from) / (to - from) * (line.height - 14)
            }

            Repeater {
                model: root.range.to - root.range.from + 1

                Item {
                    id: hourRow
                    required property int index
                    readonly property real lineY: line.yOf((root.range.from + index) * 60)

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
                        width:  line.width - root.axisW
                        height: 1
                        color:  Qt.alpha(Theme.border, 0.10)
                    }
                }
            }

            Repeater {
                model: root.menu.laneLayout(root.timed)

                TimeBlock {
                    required property var modelData
                    readonly property real slotW: (line.width - root.axisW - 10) / modelData.lanes
                    readonly property real yTop: line.yOf(Math.max(modelData.item.s, root.range.from * 60))
                    readonly property real yBottom: line.yOf(Math.min(modelData.item.e, root.range.to * 60))

                    item:     modelData.item
                    menu:     root.menu
                    detailed: true
                    x:        root.axisW + 6 + modelData.lane * slotW
                    width:    slotW - (modelData.lanes > 1 ? 4 : 0)
                    y:        yTop + 1
                    height:   Math.max(18, yBottom - yTop - 3)
                }
            }

            NowLine {
                x:       root.axisW
                width:   parent.width - root.axisW
                visible: root.menu.selectedDate === root.menu.todayStr
                         && root.menu.nowMinutes >= root.range.from * 60
                         && root.menu.nowMinutes <= root.range.to * 60
                y:       line.yOf(root.menu.nowMinutes) - 1
            }

            Text {
                x:     root.axisW
                width: parent.width - root.axisW
                y:     parent.height * 0.4
                horizontalAlignment: Text.AlignHCenter
                visible:        root.timed.length === 0
                text:           "Nothing planned"
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
        }
    }
}
