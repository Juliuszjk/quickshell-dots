import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../theme.js" as Theme

// SearchBar — calendar window search pill; emits searchChanged(q) as you type.

Rectangle {
    id: root

    property string query: ""

    signal searchChanged(string q)

    implicitHeight: 34
    radius:         height / 2
    color:          Theme.subtleFill
    border.width:   1
    border.color:   searchTi.activeFocus ? Qt.alpha(Theme.accent, 0.6) : Theme.outline
    Behavior on border.color { ColorAnimation { duration: 100 } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 6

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
            // The owner feeds the text back through `query`, so clearing it there
            // clears the field
            onTextChanged: if (text !== root.query) root.searchChanged(text)

            Text {
                visible: !parent.text
                text: "Search"
                color: Theme.fgMuted
                opacity: 0.7
                font: parent.font
            }
        }
    }

    function forceActiveFocus() { searchTi.forceActiveFocus() }
}
