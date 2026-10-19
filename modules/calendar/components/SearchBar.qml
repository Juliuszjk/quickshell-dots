import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root

    property string query: ""
    property color fg: "#ffffff"
    property color accent: "#89b4fa"
    property color borderColor: "#45475a"
    property color muted: "#a6adc8"
    property string fontText: "Inter"
    property string fontIcon: "JetBrainsMono Nerd Font"

    signal searchChanged(string q)

    height: 36
    radius: 8
    color: Qt.rgba(fg.r, fg.g, fg.b, 0.05)
    border.width: 1
    border.color: searchTi.activeFocus ? accent : borderColor

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 8

        Label {
            text: "󰍉"
            font.family: root.fontIcon
            font.pixelSize: 14
            color: root.muted
        }
        TextInput {
            id: searchTi
            Layout.fillWidth: true
            verticalAlignment: TextInput.AlignVCenter
            font.family: root.fontText
            font.pixelSize: 13
            color: root.fg
            clip: true
            text: root.query
            onTextChanged: {
                root.query = text
                root.searchChanged(text)
            }

            Text {
                visible: !parent.text
                text: "Search events..."
                color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.3)
                font: parent.font
            }
        }
    }
}
