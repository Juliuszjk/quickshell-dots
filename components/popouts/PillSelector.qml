import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: pills

    property var ctx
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
                   ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.15)
                   : (hover.containsMouse ? ctx.shell.cBgAlt : "transparent")
            border.width: 1
            border.color: on
                          ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.4)
                          : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 3

                Label {
                    text: modelData.i
                    font.family: ctx.shell.fontIcon
                    font.pixelSize: 18
                    color: pill.on ? ctx.shell.cPrimary : ctx.shell.cMuted
                    Layout.alignment: Qt.AlignHCenter
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                Label {
                    text: modelData.l
                    font.family: ctx.shell.fontText
                    font.pixelSize: 12
                    font.weight: pill.on ? 800 : 500
                    color: pill.on ? ctx.shell.cPrimary : ctx.shell.cFg
                    Layout.alignment: Qt.AlignHCenter
                }
            }

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    ctx.shell.focusCard()
                    pills.selected(modelData.v)
                }
            }
        }
    }
}
