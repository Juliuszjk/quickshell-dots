import QtQuick
import "../../../theme.js" as Theme

// TypeChip — small caps label in a tonal pill: a class type in its colour, or a
// neutral outlined one for the user's own events.

Rectangle {
    id: root

    property string label:   ""
    property color  tint:    Theme.fgMuted
    property bool   neutral: false

    implicitWidth:  lbl.implicitWidth + 12
    implicitHeight: lbl.implicitHeight + 2
    radius:         6
    color:          root.neutral ? Theme.subtleFill : Qt.alpha(root.tint, 0.16)
    border.width:   root.neutral ? 1 : 0
    border.color:   Theme.outline

    Text {
        id: lbl
        anchors.centerIn: parent
        text:                root.label
        font.family:         Theme.textFont
        font.pixelSize:      10
        font.weight:         700
        font.capitalization: Font.AllUppercase
        font.letterSpacing:  0.4
        color:               root.neutral ? Theme.fgMuted : root.tint
    }
}
