import QtQuick
import QtQuick.Controls
import "../../../theme.js" as Theme
import "../../../services" as Svc

// EventList — search results across all events.

ListView {
    id: root

    required property string searchQuery

    signal editRequested(var event)
    signal deleteRequested(var event)

    clip: true
    model: searchQuery ? Svc.CalendarService.searchEvents(searchQuery) : []
    spacing: 8
    topMargin: 12
    bottomMargin: 12
    leftMargin: 20
    rightMargin: 20
    ScrollBar.vertical: ScrollBar { active: true; width: 4 }

    delegate: EventCard {
        searchQuery: root.searchQuery
        onEditRequested: function(evt) { root.editRequested(evt) }
        onDeleteRequested: function(evt) { root.deleteRequested(evt) }
    }

    Label {
        anchors.centerIn: parent
        visible: root.count === 0 && !Svc.CalendarService.loading
        text: Svc.CalendarService.ready ? "No matches found" : "Loading…"
        font.family: Theme.textFont
        font.pixelSize: 14
        color: Theme.fgMuted
    }
}
