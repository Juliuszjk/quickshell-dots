import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// StatusNote — centred note for the Media tab's empty, loading and error
// states: glyph, title, an optional detail line and an optional accent button.

ColumnLayout {
    id: root

    property string glyph:  ""
    property string title:  ""
    property string detail: ""
    property string action: ""   // button label; empty hides it

    signal actionClicked()

    spacing: 6

    Text {
        Layout.alignment: Qt.AlignHCenter
        visible:        root.glyph !== ""
        text:           root.glyph
        font.family:    Theme.iconFont
        font.pixelSize: 32
        color:          Theme.fgMuted
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        text:           root.title
        font.family:    Theme.textFont
        font.pixelSize: 15
        font.weight:    600
        color:          Theme.fgMain
    }
    Text {
        Layout.alignment:      Qt.AlignHCenter
        Layout.maximumWidth:   360
        visible:               root.detail !== ""
        text:                  root.detail
        wrapMode:              Text.WordWrap
        horizontalAlignment:   Text.AlignHCenter
        font.family:           Theme.textFont
        font.pixelSize:        12
        color:                 Theme.fgMuted
    }
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 8
        visible:        root.action !== ""
        implicitWidth:  label.implicitWidth + 32
        implicitHeight: 36
        radius:         height / 2
        color:          mouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
        scale:          mouse.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        Text {
            id: label
            anchors.centerIn: parent
            text:           root.action
            font.family:    Theme.textFont
            font.pixelSize: 13
            font.weight:    600
            color:          Theme.fgOnAccent
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    root.actionClicked()
        }
    }
}
