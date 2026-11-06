import QtQuick
import "../../../theme.js" as Theme

// Carousel — wallpaper cards around a large selected one. `pos` eases towards
// the selected virtual index `vi`; while looping (no search or filter) vi runs
// past the list's ends and wraps, otherwise it stays inside the results.

Item {
    id: root

    property var           results:   []
    property bool          looping:   false
    property int           vi:        0
    property PickerPalette pc
    property int           cardW:     768
    property int           cardH:     432
    property int           sideW:     136
    property int           gap:       Theme.padCard
    property string        emptyText: ""

    readonly property int slots: 17     // odd: the centre and 8 cards each side

    // The owner sets it around a vi change that must not slide (new search or filter)
    property bool instant: false
    property real pos:     vi
    Behavior on pos {
        enabled: !root.instant
        NumberAnimation { duration: 380; easing.type: Easing.OutCubic }
    }

    signal picked(int v)     // a side card was clicked
    signal activated()       // the selected card was clicked

    Repeater {
        model: root.slots
        delegate: Card { carousel: root }
    }

    Text {
        anchors.centerIn: parent
        visible:          root.results.length === 0 && root.emptyText !== ""
        text:             root.emptyText
        color:            root.pc.fgMain
        font.family:      Theme.textFont
        font.pixelSize:   20
    }
}
