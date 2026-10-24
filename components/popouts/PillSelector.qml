import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme.js" as Theme

// PillSelector — row of pills to pick one value from `model` ({ l, i, v });
// controlled: emits selected(value), the owner sets currentValue.

RowLayout {
    id: pills

    property var model
    property int currentValue: 0
    property bool fillWidth: true

    signal selected(int value)

    spacing: 8

    Repeater {
        model: pills.model

        delegate: Rectangle {
            id: pill
            Layout.fillWidth: pills.fillWidth
            height: 52
            radius: 12

            property bool on: pills.currentValue === modelData.v

            color: on
                   ? Qt.alpha(Theme.accent, 0.15)
                   : (hover.containsMouse ? Theme.subtleFill : "transparent")
            border.width: 1
            border.color: on
                          ? Qt.alpha(Theme.accent, 0.4)
                          : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 3

                Label {
                    text: modelData.i
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                    color: pill.on ? Theme.accent : Theme.fgMuted
                    Layout.alignment: Qt.AlignHCenter
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                Label {
                    text: modelData.l
                    font.family: Theme.textFont
                    font.pixelSize: 12
                    font.weight: pill.on ? 800 : 500
                    color: pill.on ? Theme.accent : Theme.fgMain
                    Layout.alignment: Qt.AlignHCenter
                }
            }

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    pills.selected(modelData.v)
                }
            }
        }
    }
}
