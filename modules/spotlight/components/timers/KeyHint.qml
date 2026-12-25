import QtQuick
import "../../../../theme.js" as Theme

// KeyHint — a key cap and what it does, for the footers of the timer and
// stopwatch views, the GIF view and the finished-timer popup.

Row {
    id: root

    property string keys:  ""
    property string label: ""

    spacing: 4

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth:  keyText.implicitWidth + 10
        implicitHeight: 18
        radius:       6
        color:        Theme.bgItem
        border.width: 1
        border.color: Theme.outline

        Text {
            id: keyText
            anchors.centerIn: parent
            text:           root.keys
            font.family:    Theme.textFont
            font.pixelSize: 10
            font.weight:    Font.DemiBold
            color:          Theme.fgMain
        }
    }
    Text {
        visible:        root.label !== ""
        anchors.verticalCenter: parent.verticalCenter
        text:           root.label
        font.family:    Theme.textFont
        font.pixelSize: 11
        color:          Theme.fgMuted
    }
}
