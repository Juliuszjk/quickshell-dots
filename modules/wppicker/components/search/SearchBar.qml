import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import "../../../../theme.js" as Theme

// SearchBar — wallpaper picker search field; also forwards arrow keys, Enter and
// Escape to the picker.

Rectangle {
    id: root

    property alias text: inputField.text
    property bool  overlayMode: false
    property bool  dimmed:       false

    signal filterChanged(string query)
    signal navigateHorizontal(int delta)
    signal confirm()
    signal dismiss()

    width:  750
    height: 64

    color:        Theme.bgCard
    radius:       Theme.radiusOuter
    border.width: 1
    border.color: inputField.activeFocus ? Theme.accent : Theme.border
    Behavior on border.color { ColorAnimation { duration: 150 } }

    opacity: dimmed ? 0.25 : 1.0
    Behavior on opacity { NumberAnimation { duration: 200 } }

    layer.enabled: true
    layer.effect: DropShadow {
        radius:         32
        samples:        48
        color:          Qt.rgba(0, 0, 0, 0.6)
        verticalOffset: 8
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
        spacing: 16

        Label {
            text:           ""
            font.family:    Theme.iconFont
            font.pixelSize: 22
            color:          Theme.accentBlue
        }

        TextInput {
            id:                inputField
            Layout.fillWidth:  true
            color:             Theme.fgMain
            font.family:       Theme.textFont
            font.pixelSize:    22
            verticalAlignment: TextInput.AlignVCenter
            clip:              true

            Keys.onRightPressed:  (e) => { root.navigateHorizontal(1);  e.accepted = true }
            Keys.onLeftPressed:   (e) => { root.navigateHorizontal(-1); e.accepted = true }
            Keys.onReturnPressed: root.confirm()
            Keys.onEscapePressed: root.dismiss()
            onTextChanged:        { if (!root.overlayMode) root.filterChanged(text) }
        }
    }

    function focusInput() {
        inputField.forceActiveFocus()
    }
}
