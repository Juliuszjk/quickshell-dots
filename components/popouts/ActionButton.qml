import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: btn

    property var shell
    property string icon: ""
    property string label: ""
    property bool fillWidth: true

    signal activated()

    Layout.fillWidth: btn.fillWidth
    height: 38
    radius: 12
    color: mouse.containsMouse
           ? Qt.rgba(shell.cPrimary.r, shell.cPrimary.g, shell.cPrimary.b, 0.10)
           : "transparent"
    border.width: 1
    border.color: mouse.containsMouse
                  ? Qt.rgba(shell.cPrimary.r, shell.cPrimary.g, shell.cPrimary.b, 0.35)
                  : shell.cBorder
    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        anchors.centerIn: parent
        spacing: 6

        Label {
            text: btn.icon
            font.family: shell.fontIcon
            font.pixelSize: 18
            color: shell.cFg
        }
        Label {
            text: btn.label
            font.family: shell.fontText
            font.pixelSize: 13
            font.weight: 800
            color: shell.cFg
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            shell.focusCard()
            btn.activated()
        }
    }
}
