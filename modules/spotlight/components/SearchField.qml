import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../../theme.js" as Theme

// SearchField — Spotlight's input row: the mode glyph and the text input.
// Navigation keys are reported as signals; Content decides what they do.

Rectangle {
    id: root

    property string modeIcon:    ""
    property bool   modeActive:  false
    property bool   tabCaptures: false   // Tab swaps languages instead of moving focus
    property var    keyHandler:  null    // optional (event) => bool, sees every key first (the /gif grid)
    property alias  text:        input.text
    property alias  input:       input

    signal moveRequested(int step)
    signal accepted()
    signal escaped()
    signal tabPressed()
    signal emptyBackspace()          // Backspace on an empty field while a mode is active
    signal edited(string text)

    color:        Theme.bgItem
    radius:       Theme.radiusInner
    border.width: 1
    border.color: input.activeFocus ? Theme.accent : "transparent"
    Behavior on border.color { ColorAnimation { duration: 150 } }

    RowLayout {
        anchors { fill: parent; margins: 16 }
        spacing: 16

        Label {
            text:           root.modeIcon
            font.family:    Theme.iconFont
            font.pixelSize: 22
            color:          root.modeActive ? Theme.accentBlue : Theme.fgMuted
        }

        TextInput {
            id:                input
            Layout.fillWidth:  true
            color:             Theme.fgMain
            font.family:       Theme.textFont
            font.pixelSize:    22
            verticalAlignment: TextInput.AlignVCenter
            clip:              true

            Keys.onPressed: (e) => {
                if (root.keyHandler && root.keyHandler(e)) { e.accepted = true; return }
                switch (e.key) {
                case Qt.Key_Tab:
                    if (root.tabCaptures) { root.tabPressed(); e.accepted = true }
                    break
                case Qt.Key_Backspace:
                    if (text.length === 0 && root.modeActive) { root.emptyBackspace(); e.accepted = true }
                    break
                case Qt.Key_Down:   root.moveRequested(1);  e.accepted = true; break
                case Qt.Key_Up:     root.moveRequested(-1); e.accepted = true; break
                case Qt.Key_Return:
                case Qt.Key_Enter:  root.accepted();        e.accepted = true; break
                case Qt.Key_Escape: root.escaped();         e.accepted = true; break
                }
            }

            onTextChanged: root.edited(text)
        }
    }
}
