import QtQuick
import QtQuick.Controls

Rectangle {
    id: ef

    property string placeholder: ""
    property string text:        ""
    property alias  echoMode:    ti.echoMode

    property color fg:     "#ffffff"
    property color accent: "#89b4fa"
    property color borderColor: "#45475a"
    property string fontText: "Inter"

    signal fieldTextChanged(string t)
    signal fieldAccepted()

    height: 38; radius: 8
    color:  ti.activeFocus
            ? Qt.rgba(accent.r, accent.g, accent.b, 0.08)
            : Qt.rgba(fg.r, fg.g, fg.b, 0.05)
    border.width: 1
    border.color: ti.activeFocus
                  ? Qt.rgba(accent.r, accent.g, accent.b, 0.6)
                  : borderColor
    Behavior on color { ColorAnimation { duration: 100 } }
    Behavior on border.color { ColorAnimation { duration: 100 } }

    Label {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        visible: ti.text.length === 0
        text: ef.placeholder
        font.family: ef.fontText
        font.pixelSize: 14
        color: Qt.rgba(fg.r, fg.g, fg.b, 0.3)
    }

    TextInput {
        id: ti
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        verticalAlignment: TextInput.AlignVCenter
        text: ef.text
        font.family: ef.fontText
        font.pixelSize: 14
        color: ef.fg
        clip: true
        onTextChanged: ef.fieldTextChanged(text)
        Keys.onReturnPressed: ef.fieldAccepted()
    }

    function forceActiveFocus() { ti.forceActiveFocus() }
}
