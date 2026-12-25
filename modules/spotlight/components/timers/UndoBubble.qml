import QtQuick
import "../../../../theme.js" as Theme
import "../../../../utils"

// UndoBubble — "Removed …" with an Undo button, shown over the key hints for a
// while after a preset or an alarm is removed.

Rectangle {
    id: root
    property bool   shown: false
    property string text:  ""
    // The last text stays while the bubble fades out
    property string _label: ""
    onTextChanged: if (text !== "") _label = text

    signal undo()

    implicitWidth:  undoRow.implicitWidth + 2 * Theme.padCard
    implicitHeight: Theme.itemH
    radius:       height / 2
    color:        Theme.bgCard
    border.width: 1
    border.color: Theme.outline
    visible: opacity > 0
    opacity: shown ? 1 : 0
    scale:   shown ? 1 : 0.92
    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
    Behavior on scale   { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

    Row {
        id: undoRow
        anchors.centerIn: parent
        spacing: Theme.gapCard

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           root._label
            font.family:    Theme.textFont
            font.pixelSize: 13
            color:          Theme.fgMain
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth:  undoText.implicitWidth + 20
            implicitHeight: Theme.itemH - 12
            radius:  height / 2
            color:   undoMouse.containsMouse ? Colors.hoverPillStrong : Colors.hoverPill
            Text {
                id: undoText
                anchors.centerIn: parent
                text:           "Undo"
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    Font.DemiBold
                color:          Theme.accent
            }
            MouseArea {
                id: undoMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    root.undo()
            }
        }
    }
}
