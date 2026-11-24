import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// Caption — small uppercase section label in the Media tab's lists.

Text {
    Layout.leftMargin:  4
    Layout.topMargin:   2
    font.family:        Theme.textFont
    font.pixelSize:     11
    font.weight:        600
    font.letterSpacing: 0.6
    font.capitalization: Font.AllUppercase
    color:              Theme.fgMuted
}
