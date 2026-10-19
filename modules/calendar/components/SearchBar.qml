import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../theme.js" as Theme

// SearchBar — calendar menu search field; emits searchChanged(q) as you type.

Rectangle {
    id: root

    property string query: ""

    signal searchChanged(string q)

    height: 36
    radius: 8
    color: Qt.alpha(Theme.fgMain, 0.05)
    border.width: 1
    border.color: searchTi.activeFocus ? accent : Theme.border

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 8

        Label {
            text: "󰍉"
            font.family: Theme.iconFont
            font.pixelSize: 14
            color: Theme.fgMuted
        }
        TextInput {
            id: searchTi
            Layout.fillWidth: true
            verticalAlignment: TextInput.AlignVCenter
            font.family: Theme.textFont
            font.pixelSize: 13
            color: Theme.fgMain
            clip: true
            text: root.query
            onTextChanged: {
                root.query = text
                root.searchChanged(text)
            }

            Text {
                visible: !parent.text
                text: "Search events..."
                color: Qt.alpha(Theme.fgMain, 0.3)
                font: parent.font
            }
        }
    }
}
