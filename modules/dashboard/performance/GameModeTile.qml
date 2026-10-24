import QtQuick
import QtQuick.Layouts
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../shared" as Shared

// GameModeTile — game mode switch (Svc.GameMode: no animations, blur or gaps)
// under the battery tank. The whole tile toggles it.

Shared.Tile {
    id: root

    implicitWidth:  150
    implicitHeight: column.implicitHeight + Theme.padCard * 2
    color: Svc.GameMode.active ? Qt.alpha(Theme.accent, 0.16) : (hover.containsMouse ? Theme.subtleFillHover : Theme.subtleFill)
    Behavior on color { ColorAnimation { duration: 150 } }

    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.padCard + 2 }
        spacing: 6

        RowLayout {
            Text {
                Layout.fillWidth: true
                text:           "󰊴"
                font.family:    Theme.iconFont
                font.pixelSize: 22
                color:          Svc.GameMode.active ? Theme.accent : Theme.fgMuted
            }
            Lib.Toggle {
                checked: Svc.GameMode.active
            }
        }
        Text {
            text:           "Game mode"
            font.family:    Theme.textFont
            font.pixelSize: 14
            font.weight:    600
            color:          Theme.fgMain
        }
        Text {
            Layout.fillWidth: true
            text:           "No animations, blur or gaps"
            wrapMode:       Text.WordWrap
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          Theme.fgMuted
        }
    }

    // Above the switch, so a click anywhere toggles exactly once
    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    Svc.GameMode.toggle()
    }
}
