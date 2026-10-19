import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme

// StatPill — one weather figure (icon, value, caption), e.g. humidity or wind.

Rectangle {
    property string iconLabel:  ""
    property string valueLabel: ""
    property string titleLabel: ""
    Layout.fillWidth:  true
    implicitHeight:    56
    color:  Theme.bgItem
    radius: Theme.radiusInner

    RowLayout {
        anchors.centerIn: parent
        spacing: 10

        Text {
            text:           iconLabel
            font.family:    Theme.iconFont
            font.pixelSize: 20
            color:          Theme.accent
        }
        ColumnLayout {
            spacing: 0
            Text {
                text:           valueLabel
                font.family:    Theme.textFont
                font.pixelSize: 18
                font.weight:    Font.Medium
                color:          Theme.fgMain
            }
            Text {
                text:           titleLabel
                font.family:    Theme.textFont
                font.pixelSize: 10
                color:          Theme.fgMuted
                opacity:        0.6
            }
        }
    }
}
