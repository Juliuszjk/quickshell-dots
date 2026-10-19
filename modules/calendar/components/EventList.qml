import QtQuick
import QtQuick.Controls

ListView {
    id: root

    required property var engine
    required property string selectedDate
    required property string searchQuery

    property color fg: "#ffffff"
    property color accent: "#89b4fa"
    property color muted: "#a6adc8"
    property color bgAlt: "#313244"
    property color borderColor: "#45475a"
    property color red: "#f38ba8"
    property string fontText: "Inter"
    property string fontIcon: "JetBrainsMono Nerd Font"

    signal editRequested(var event)
    signal deleteRequested(var event)

    clip: true
    model: searchQuery ? engine.searchEvents(searchQuery) : engine.eventsForDate(selectedDate)
    spacing: 8
    topMargin: 12
    bottomMargin: 12
    leftMargin: 20
    rightMargin: 20
    ScrollBar.vertical: ScrollBar { active: true; width: 4 }

    delegate: EventCard {
        searchQuery: root.searchQuery
        fg: root.fg
        accent: root.accent
        muted: root.muted
        bgAlt: root.bgAlt
        borderColor: root.borderColor
        red: root.red
        fontText: root.fontText
        fontIcon: root.fontIcon
        onEditRequested: function(evt) { root.editRequested(evt) }
        onDeleteRequested: function(evt) { root.deleteRequested(evt) }
    }

    Label {
        anchors.centerIn: parent
        visible: root.count === 0 && !engine.loading
        text: engine.ready
              ? (root.searchQuery ? "No matches found" : "No events")
              : "Loading…"
        font.family: root.fontText
        font.pixelSize: 14
        color: root.muted
    }
}
