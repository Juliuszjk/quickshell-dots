import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// SectionHead — a section header of the Media tab's home: uppercase caption,
// an optional muted note on the right and any extra items after it (the
// shelf's ‹ › buttons), laid out directly so a hidden one takes no width or
// spacing.

RowLayout {
    id: root

    property string title: ""
    property string meta:  ""

    Layout.fillWidth:       true
    Layout.preferredHeight: 26
    Layout.leftMargin:      4
    Layout.rightMargin:     4
    spacing: 8

    Text {
        Layout.fillWidth: true
        text:                root.title
        font.family:         Theme.textFont
        font.pixelSize:      11
        font.weight:         600
        font.letterSpacing:  0.6
        font.capitalization: Font.AllUppercase
        color:               Theme.fgMuted
    }
    Text {
        visible:        root.meta !== ""
        text:           root.meta
        font.family:    Theme.textFont
        font.pixelSize: 12
        color:          Theme.fgMuted
    }
}
