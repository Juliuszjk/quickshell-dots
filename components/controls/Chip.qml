import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme

// Chip — small pill-shaped label with an optional icon glyph.
// Pass icon: "" or text: "" to hide either element.

Rectangle {
    id: root

    property string icon: ""
    property string text: ""

    readonly property color cBg:     Theme.bgItem
    readonly property color cBorder: Qt.rgba(1, 1, 1, 0.06)   // subtle white rim
    readonly property color cIcon:   Theme.accent
    readonly property color cText:   Theme.fgMain


    // ── SETUP ─────────────────────────────────────────────────────────────────
    radius:         999   // fully rounded
    color:          root.cBg
    border.width:   1
    border.color:   root.cBorder
    implicitHeight: 20
    implicitWidth:  row.implicitWidth + 14

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    RowLayout {
        id:              row
        anchors.centerIn:parent
        spacing:         4

        Text {
            visible:        root.icon !== ""
            text:           root.icon
            font.family:    Theme.iconFont
            font.pixelSize: 15
            font.weight:    900
            color:          root.cIcon
        }
        Text {
            visible:        root.text !== ""
            text:           root.text
            font.family:    Theme.textFont
            font.pixelSize: 15
            font.weight:    800
            color:          root.cText
        }
    }
}
