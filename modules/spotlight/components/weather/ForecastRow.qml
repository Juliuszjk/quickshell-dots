import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Svc

// ForecastRow — one forecast day: name, icon, description, and the min–max range
// as a bar on the week's temperature scale.

Item {
    id: root

    required property var  modelData
    required property int  index
    required property real weekMin    // coldest and warmest of the shown days,
    required property real weekSpan   // so every bar uses the same scale

    Layout.fillWidth: true
    implicitHeight:   42

    // Row separator (hidden for first item)
    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height:  1
        color:   Theme.outline
        visible: index > 0
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
        spacing: 0

        // Day name
        Text {
            text:           Svc.Weather.dayLabel(modelData.date)
            font.family:    Theme.textFont
            font.pixelSize: 14
            font.weight:    text === "Today" ? Font.Medium : Font.Normal
            color:          text === "Today" ? Theme.accent : Theme.fgMain
            Layout.preferredWidth: 56
        }

        // Condition icon
        Text {
            text:           Svc.Weather.iconForId(modelData.id)
            font.family:    Theme.iconFont
            font.pixelSize: 17
            color:          Theme.accent
            Layout.preferredWidth: 28
            horizontalAlignment:   Text.AlignHCenter
        }

        // Condition description
        Text {
            text:           modelData.desc
            font.family:    Theme.textFont
            font.pixelSize: 13
            color:          Theme.fgMuted
            elide:          Text.ElideRight
            Layout.fillWidth: true
        }

        // Min / bar / max temperature
        RowLayout {
            spacing: 6

            Text {
                text:           modelData.temp_min + "°"
                font.family:    Theme.textFont
                font.pixelSize: 13
                color:          Theme.fgMuted
                opacity:        0.55
                Layout.preferredWidth: 32
                horizontalAlignment:   Text.AlignRight
            }

            // Relative temperature range bar
            Rectangle {
                implicitWidth:  64
                implicitHeight: 4
                radius: 2
                color:  Theme.outline

                Rectangle {
                    x:      ((modelData.temp_min - root.weekMin) / root.weekSpan) * parent.width
                    width:  Math.max(8, ((modelData.temp_max - modelData.temp_min) / root.weekSpan) * parent.width)
                    height: parent.height
                    radius: 2
                    color:  Theme.accent
                    opacity: 0.9
                }
            }

            Text {
                text:           modelData.temp_max + "°"
                font.family:    Theme.textFont
                font.pixelSize: 13
                color:          Theme.fgMain
                Layout.preferredWidth: 32
            }
        }
    }
}
