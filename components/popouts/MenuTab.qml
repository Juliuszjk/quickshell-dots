import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: tab

    property string text: ""
    property bool active: false
    property var shell
    signal clicked()

    height: 32
    radius: 8
    color: active
           ? Qt.rgba(shell.cPrimary.r, shell.cPrimary.g, shell.cPrimary.b, 0.15)
           : (mouse.containsMouse ? shell.cBgAlt : "transparent")
    border.width: 1
    border.color: active
                  ? Qt.rgba(shell.cPrimary.r, shell.cPrimary.g, shell.cPrimary.b, 0.4)
                  : "transparent"

    Behavior on color { ColorAnimation { duration: 150 } }

    Label {
        anchors.centerIn: parent
        text: tab.text
        font.family: shell.fontText
        font.pixelSize: tab.height > 31 ? 12 : 13
        font.weight: tab.active ? 800 : 500
        color: tab.active ? shell.cPrimary : shell.cFg
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            shell.focusCard()
            tab.clicked()
        }
    }
}
