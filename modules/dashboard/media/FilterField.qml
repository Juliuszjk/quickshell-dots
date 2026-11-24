import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// FilterField — small field filtering an opened playlist's tracks in the Media
// tab; the SearchField's look at item height. Esc clears it (once empty, Esc
// goes on to the tab).

Rectangle {
    id: root

    property alias text: input.text
    property string placeholder: "Filter songs"

    readonly property bool typing: input.text !== ""

    implicitWidth:  180
    implicitHeight: Theme.itemH
    radius:       Theme.radiusInner
    color:        root.typing ? Theme.subtleFillHover : Theme.subtleFill
    border.width: 1
    border.color: root.typing || input.activeFocus ? Theme.accent : Theme.outline
    Behavior on color        { ColorAnimation { duration: 150 } }
    Behavior on border.color { ColorAnimation { duration: 150 } }

    MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.IBeamCursor
        onClicked:    input.forceActiveFocus()
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        spacing: 8

        Text {
            text:           "󰈲"
            font.family:    Theme.iconFont
            font.pixelSize: 15
            color:          root.typing ? Theme.accent : Theme.fgMuted
        }
        TextInput {
            id: input
            Layout.fillWidth: true
            clip:              true
            font.family:       Theme.textFont
            font.pixelSize:    13
            color:             Theme.fgMain
            selectionColor:    Qt.alpha(Theme.accent, 0.4)
            selectedTextColor: Theme.fgMain
            cursorDelegate: Rectangle {
                width:   1.5
                color:   Theme.accent
                visible: input.activeFocus
            }
            Keys.onEscapePressed: (event) => {
                if (input.text !== "") input.text = ""
                else event.accepted = false
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.typing
                text:    root.placeholder
                font:    input.font
                color:   Theme.fgMuted
            }
        }
        Text {
            visible:        root.typing
            text:           "󰅖"
            font.family:    Theme.iconFont
            font.pixelSize: 15
            color:          clearMouse.containsMouse ? Theme.fgMain : Theme.fgMuted

            MouseArea {
                id: clearMouse
                anchors { fill: parent; margins: -6 }
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    input.text = ""
            }
        }
    }
}
