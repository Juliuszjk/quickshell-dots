import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"
import "../../../components/widgets"

// CalendarTile — month grid with event dots (CalendarService), after Caelestia's
// dashboard calendar. Chevrons or the wheel change the month, the title returns
// to today; clicking a day asks for the full calendar menu on that day.

Tile {
    id: root

    property bool active: true
    property var  viewMonth: root._thisMonth()

    signal dayClicked(string dateStr)

    implicitWidth:  300
    implicitHeight: column.implicitHeight + Theme.padCard * 2

    function _thisMonth() {
        const n = new Date()
        return new Date(n.getFullYear(), n.getMonth(), 1)
    }

    function shiftMonth(delta) {
        root.viewMonth = new Date(root.viewMonth.getFullYear(), root.viewMonth.getMonth() + delta, 1)
    }

    // Back to the current month whenever the Dashboard opens
    onActiveChanged: if (active) root.viewMonth = root._thisMonth()

    // ── CHEVRON ───────────────────────────────────────────────────────────────
    component Chevron: Rectangle {
        property string glyph: ""
        signal tapped()

        Layout.preferredWidth:  28
        Layout.preferredHeight: 28
        radius: 14
        color:  chevHover.hovered ? Theme.subtleFillHover : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }

        Text {
            anchors.centerIn: parent
            text:           parent.glyph
            font.family:    Theme.iconFont
            font.pixelSize: 16
            color:          Theme.accent
        }
        HoverHandler { id: chevHover; cursorShape: Qt.PointingHandCursor }
        TapHandler   { onTapped: parent.tapped() }
    }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        id: column
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.padCard }
        spacing: 4

        RowLayout {
            Layout.fillWidth: true

            Chevron { glyph: "󰅁"; onTapped: root.shiftMonth(-1) }

            Text {
                Layout.fillWidth:    true
                horizontalAlignment: Text.AlignHCenter
                text:           Dates.monthLabel(root.viewMonth)
                font.family:    Theme.textFont
                font.pixelSize: 14
                font.weight:    600
                color:          Theme.accent

                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler   { onTapped: root.viewMonth = root._thisMonth() }
            }

            Chevron { glyph: "󰅂"; onTapped: root.shiftMonth(1) }
        }

        DayGrid {
            Layout.fillWidth: true
            viewMonth:    root.viewMonth
            selectedDate: ""
            hasEvents:    dateStr => Svc.CalendarService.eventsForDate(dateStr).length > 0
            onDateClicked: dateStr => root.dayClicked(dateStr)
        }
    }

    WheelHandler {
        onWheel: (event) => root.shiftMonth(event.angleDelta.y > 0 ? -1 : 1)
    }
}
