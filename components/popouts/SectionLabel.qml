import QtQuick
import QtQuick.Controls
import "../../theme.js" as Theme

Label {
    property string sectionText: ""

    text: sectionText
    font.family: Theme.textFont
    font.pixelSize: 11
    font.weight: 700
    color: Theme.fgMuted
    opacity: 0.8
}
