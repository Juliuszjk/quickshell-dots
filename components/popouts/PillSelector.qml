import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme.js" as Theme

// PillSelector — one segmented choice from `model` ({ l, i, v }): the options
// sit on a shared track, so a row reads as a single control, and the picked
// one is lifted in the accent; controlled: emits selected(value), the owner
// sets currentValue.

Rectangle {
    id: pills

    property var model
    property int currentValue: 0
    property bool fillWidth: true

    signal selected(int value)

    implicitHeight: row.implicitHeight + 8
    implicitWidth:  row.implicitWidth + 8
    radius: 16
    color:  Theme.subtleFill
    border.width: 1
    border.color: Qt.alpha(Theme.fgMain, 0.06)

    RowLayout {
        id: row
        anchors { fill: parent; margins: 4 }
        spacing: 4

        Repeater {
            model: pills.model

            delegate: Rectangle {
                id: pill
                Layout.fillWidth: pills.fillWidth
                Layout.preferredHeight: 52
                radius: 12

                property bool on: pills.currentValue === modelData.v

                color: on
                       ? Qt.alpha(Theme.accent, 0.18)
                       : (hover.containsMouse ? Theme.subtleFillHover : "transparent")
                border.width: 1
                border.color: on
                              ? Qt.alpha(Theme.accent, 0.45)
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
}
