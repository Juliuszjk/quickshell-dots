import QtQuick
import QtQuick.Layouts
import "./controls" as Controls
import "../../../theme.js" as Theme
import "../../../services" as Svc

// CalendarHeader — the window's title bar and toolbar: glyph, previous / next,
// shown range, Today, Week / Month, the Classes layer filter, search, New event
// and close. Dragging its empty parts moves the window.

Rectangle {
    id: root

    required property var menu

    signal dragStarted()

    implicitHeight: 56
    color:          "transparent"

    DragHandler {
        target: null
        onActiveChanged: if (active) root.dragStarted()
    }

    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color:  Theme.outline
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 18; rightMargin: 12 }
        spacing: 10

        Text {
            text:           "󰃭"
            font.family:    Theme.iconFont
            font.pixelSize: 18
            color:          Theme.accent
        }

        RowLayout {
            spacing: 0
            Controls.NavBtn { icon: "󰅁"; onClicked: root.menu.step(-1) }
            Controls.NavBtn { icon: "󰅂"; onClicked: root.menu.step(1) }
        }

        Text {
            Layout.minimumWidth: 150
            text:           root.menu.rangeLabel
            font.family:    Theme.textFont
            font.pixelSize: 13
            font.weight:    500
            font.features:  { "tnum": 1 }
            color:          Theme.fgMuted
        }

        Controls.PillBtn {
            label: "Today"
            onClicked: root.menu.goToday()
        }

        Controls.SegToggle {
            Layout.leftMargin: 4
            options: [{ label: "Week", value: "week" }, { label: "Month", value: "month" }]
            current: root.menu.view
            onPicked: value => root.menu.view = value
        }

        Controls.FilterChip {
            visible: Svc.UsosService.configured
            label:   "Classes"
            checked: root.menu.showClasses
            onToggled: root.menu.showClasses = !root.menu.showClasses
        }

        Item { Layout.fillWidth: true }

        SearchBar {
            id: search
            Layout.preferredWidth: 160
            query: root.menu.searchQuery
            onSearchChanged: q => root.menu.searchQuery = q
        }

        Controls.PillBtn {
            primary: true
            icon:    "󰐕"
            label:   "New event"
            onClicked: root.menu.newEvent()
        }

        Controls.NavBtn {
            icon: "󰅖"
            onClicked: root.menu.close()
        }
    }

    function focusSearch() { search.forceActiveFocus() }
}
