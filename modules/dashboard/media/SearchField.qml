import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// SearchField — the Media tab's big search field. It holds the keyboard while
// the tab is shown, so typing anywhere searches; it lights up (accent outline)
// once there is text, and a clear button replaces the "type to search" hint.
// Enter emits accepted(), Tab tabPressed() (the results cycle their filter).

Rectangle {
    id: root

    property alias text: input.text

    signal accepted()
    signal tabPressed()

    function focusInput() { input.forceActiveFocus() }

    readonly property bool typing: input.text !== ""

    implicitHeight: Theme.btnH
    radius:       Theme.radiusInner
    color:        root.typing ? Theme.subtleFillHover : Theme.subtleFill
    border.width: 1
    border.color: root.typing ? Theme.accent : Theme.outline
    Behavior on color        { ColorAnimation { duration: 150 } }
    Behavior on border.color { ColorAnimation { duration: 150 } }

    MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.IBeamCursor
        onClicked:    input.forceActiveFocus()
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
        spacing: 12

        Text {
            text:           "󰍉"
            font.family:    Theme.iconFont
            font.pixelSize: 20
            color:          root.typing ? Theme.accent : Theme.fgMuted
        }

        TextInput {
            id: input
            Layout.fillWidth: true
            clip:              true
            font.family:       Theme.textFont
            font.pixelSize:    15
            color:             Theme.fgMain
            selectionColor:    Qt.alpha(Theme.accent, 0.4)
            selectedTextColor: Theme.fgMain
            cursorDelegate: Rectangle {
                width:   1.5
                color:   Theme.accent
                visible: input.activeFocus
            }
            onAccepted: root.accepted()
            Keys.onTabPressed: (event) => { root.tabPressed(); event.accepted = true }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible:        !root.typing
                text:           "Search songs, artists, albums, playlists"
                font:           input.font
                color:          Theme.fgMuted
            }
        }

        // "type to search" hint, or clear
        KeyHint {
            visible: !root.typing
            text:    "type to search"
        }
        Text {
            visible:        root.typing
            text:           "󰅖"
            font.family:    Theme.iconFont
            font.pixelSize: 18
            color:          clearMouse.containsMouse ? Theme.fgMain : Theme.fgMuted

            MouseArea {
                id: clearMouse
                anchors { fill: parent; margins: -8 }
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked: {
                    input.text = ""
                    input.forceActiveFocus()
                }
            }
        }
    }
}
