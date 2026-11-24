import QtQuick
import "../../../theme.js" as Theme

// KeyHint — small outlined key / hint chip of the Media tab ("type to search",
// "Esc").

Rectangle {
    id: root

    property alias text: label.text

    implicitWidth:  label.implicitWidth + 12
    implicitHeight: label.implicitHeight + 4
    radius:         Theme.radiusInner / 2
    color:          "transparent"
    border.width:   1
    border.color:   Theme.outline

    Text {
        id: label
        anchors.centerIn: parent
        font.family:    Theme.textFont
        font.pixelSize: 11
        color:          Theme.fgMuted
    }
}
