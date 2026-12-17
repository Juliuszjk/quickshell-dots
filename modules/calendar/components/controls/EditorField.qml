import QtQuick
import QtQuick.Controls
import "../../../../theme.js" as Theme

// EditorField — single-line input with a placeholder, used by the event editor.

Rectangle {
    id: ef

    property string placeholder: ""
    property string text:        ""
    property alias  echoMode:    ti.echoMode
    readonly property alias inputFocused: ti.activeFocus

    signal fieldTextChanged(string t)
    signal fieldAccepted()

    height: 38; radius: 8
    color:  ti.activeFocus
            ? Qt.alpha(Theme.accent, 0.08)
            : Qt.alpha(Theme.fgMain, 0.05)
    border.width: 1
    border.color: ti.activeFocus
                  ? Qt.alpha(Theme.accent, 0.6)
                  : Theme.border
    Behavior on color { ColorAnimation { duration: 100 } }
    Behavior on border.color { ColorAnimation { duration: 100 } }

    Label {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        visible: ti.text.length === 0
        text: ef.placeholder
        font.family: Theme.textFont
        font.pixelSize: 14
        color: Qt.alpha(Theme.fgMain, 0.3)
    }

    TextInput {
        id: ti
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        verticalAlignment: TextInput.AlignVCenter
        text: ef.text
        font.family: Theme.textFont
        font.pixelSize: 14
        color: Theme.fgMain
        clip: true
        onTextChanged: ef.fieldTextChanged(text)
        Keys.onReturnPressed: ef.fieldAccepted()
    }

    function forceActiveFocus() { ti.forceActiveFocus() }
    // Typing replaces the input's binding to `text`, so later outside changes are
    // pushed in by hand
    function resync() { if (ti.text !== ef.text) ti.text = ef.text }
    onTextChanged: resync()
}
