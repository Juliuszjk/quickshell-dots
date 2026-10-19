import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme

// Separator — 1px divider line. Horizontal by default; fills its layout's width.
// Set vertical: true inside a RowLayout.

Rectangle {
    property bool vertical: false

    Layout.fillWidth:  !vertical
    Layout.fillHeight: vertical
    implicitWidth:     vertical ? 1 : 0
    implicitHeight:    vertical ? 0 : 1
    color:             Theme.outline
}
