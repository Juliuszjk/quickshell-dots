import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// SearchBar — wallpaper search with a match counter. It keeps the keyboard
// focus, so it also forwards the picker's keys: ← → wallpaper, ↑ ↓ colour
// scheme, Enter apply, Esc close.

Rectangle {
    id: root

    property PickerPalette pc
    property string        counter: ""

    readonly property alias text: input.text

    signal moved(int delta)
    signal schemeMoved(int delta)
    signal confirmed()
    signal cancelled()

    implicitHeight: 64
    radius:         Theme.radiusOuter
    color:          pc.bg
    border.width:   1
    border.color:   input.activeFocus ? pc.accent : pc.border
    Behavior on border.color { ColorAnimation { duration: 150 } }

    function focusInput() { input.forceActiveFocus() }

    MouseArea { anchors.fill: parent; onClicked: input.forceActiveFocus() }

    RowLayout {
        anchors { fill: parent; leftMargin: 20; rightMargin: 22 }
        spacing: 16

        Text {
            text:           ""
            color:          root.pc.accentBlue
            font.family:    Theme.iconFont
            font.pixelSize: 22
        }

        TextInput {
            id: input
            Layout.fillWidth:  true
            color:             root.pc.fgMain
            selectionColor:    root.pc.accent
            selectedTextColor: root.pc.fgOnAccent
            font.family:       Theme.textFont
            font.pixelSize:    22
            clip:              true

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible:        input.text === ""
                text:           "Search wallpapers"
                color:          Qt.alpha(root.pc.fgMuted, 0.6)
                font:           input.font
            }

            Keys.onPressed: e => {
                switch (e.key) {
                case Qt.Key_Left:   root.moved(-1);       break
                case Qt.Key_Right:  root.moved(1);        break
                case Qt.Key_Up:     root.schemeMoved(-1); break
                case Qt.Key_Down:   root.schemeMoved(1);  break
                case Qt.Key_Return:
                case Qt.Key_Enter:  root.confirmed();     break
                case Qt.Key_Escape: root.cancelled();     break
                default: return
                }
                e.accepted = true
            }
        }

        Text {
            text:           root.counter
            color:          root.pc.fgMuted
            font.family:    Theme.textFont
            font.pixelSize: 15
            font.weight:    600
            font.features:  { "tnum": 1 }
        }
    }
}
