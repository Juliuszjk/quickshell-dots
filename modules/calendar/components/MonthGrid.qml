import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "./controls" as Controls
import "../../../utils"

Rectangle {
    id: root

    required property var viewMonth
    required property string selectedDate
    required property var engine

    property color fg: "#ffffff"
    property color accent: "#89b4fa"
    property color textOnAccent: "#11111b"
    property color textPrimary: "#cdd6f4"
    property string fontText: "Inter"
    property string fontIcon: "JetBrainsMono Nerd Font"

    signal prevMonth()
    signal nextMonth()
    signal dateSelected(string dateStr)
    signal moveSelection(int deltaDays)

    // --- REVISION: Dynamic reactive today state ---
    property string currentTodayStr: Dates.todayStr()

    Timer {
        interval: 60000 // Check every minute (60000ms)
        running: true
        repeat: true
        onTriggered: {
            let newToday = Dates.todayStr()
            if (root.currentTodayStr !== newToday) {
                root.currentTodayStr = newToday
            }
        }
    }
    // ----------------------------------------------

    color: "transparent"

    ColumnLayout {
        anchors { fill: parent; margins: 20 }
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Controls.NavBtn {
                icon: "󰅁"
                fg: root.fg
                fontIcon: root.fontIcon
                onClicked: root.prevMonth()
            }
            Label {
                text: Dates.monthLabel(root.viewMonth)
                font.family: root.fontText
                font.pixelSize: 16
                font.weight: 800
                color: root.fg
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
            }
            Controls.NavBtn {
                icon: "󰅂"
                fg: root.fg
                fontIcon: root.fontIcon
                onClicked: root.nextMonth()
            }
        }

        FocusScope {
            id: monthGrid
            Layout.fillWidth: true
            implicitHeight: grid.implicitHeight
            focus: true
            activeFocusOnTab: true

            Keys.onPressed: function(event) {
                switch (event.key) {
                    case Qt.Key_Left:
                        root.moveSelection(-1)
                        event.accepted = true
                        break
                    case Qt.Key_Right:
                        root.moveSelection(1)
                        event.accepted = true
                        break
                    case Qt.Key_Up:
                        root.moveSelection(-7)
                        event.accepted = true
                        break
                    case Qt.Key_Down:
                        root.moveSelection(7)
                        event.accepted = true
                        break
                }
            }

            HoverHandler {
                onHoveredChanged: if (hovered) monthGrid.forceActiveFocus()
            }

            TapHandler {
                onTapped: monthGrid.forceActiveFocus()
            }

            GridLayout {
                id: grid
                width: parent.width
                columns: 7
                rowSpacing: 4
                columnSpacing: 0

                Repeater {
                    model: ["M", "T", "W", "T", "F", "S", "S"]
                    delegate: Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        font.family: root.fontText
                        font.pixelSize: 12
                        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.35)
                    }
                }

                Repeater {
                    model: {
                        const blanks = Dates.firstWeekday(root.viewMonth)
                        const days   = Dates.daysInMonth(root.viewMonth)
                        return blanks + days
                    }
                    delegate: Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34

                        property int    blanks:  Dates.firstWeekday(root.viewMonth)
                        property int    dayNum:  index < blanks ? 0 : index - blanks + 1
                        property string dateStr: dayNum > 0
                            ? Dates.cellDate(root.viewMonth.getFullYear(),
                                             root.viewMonth.getMonth(), dayNum)
                            : ""
                        // REVISION: Use dynamically updated currentTodayStr instead of static Dates call
                        property bool isToday: dateStr === root.currentTodayStr
                        property bool isSel:   dateStr === root.selectedDate
                        property bool hasEvts: dateStr !== ""
                            && root.engine.eventsForDate(dateStr).length > 0

                        Rectangle {
                            anchors.centerIn: parent
                            width: 30; height: 30; radius: 15
                            visible: dayNum > 0
                            color: isToday ? root.accent : "transparent"
                            border.width: isSel && !isToday ? 2 : 0
                            border.color: root.accent
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }

                        Label {
                            anchors.centerIn: parent
                            visible: dayNum > 0
                            text: dayNum > 0 ? String(dayNum) : ""
                            font.family: root.fontText
                            font.pixelSize: 14
                            font.weight: isToday || isSel ? 800 : 400
                            color: isToday ? root.textOnAccent
                                 : isSel   ? root.textPrimary
                                 :           root.fg
                        }

                        Rectangle {
                            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                            anchors.bottomMargin: 2
                            visible: hasEvts && !isToday
                            width: 4; height: 4; radius: 2
                            color: root.accent
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: dayNum > 0
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onEntered: monthGrid.forceActiveFocus()
                            onClicked: {
                                root.dateSelected(dateStr)
                                monthGrid.forceActiveFocus()
                            }
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }

    function forceActiveFocus() { monthGrid.forceActiveFocus() }
}
