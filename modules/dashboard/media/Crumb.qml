import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// Crumb — breadcrumb over an opened playlist, album or artist in the Media tab:
// "‹ where you came from › what is open"; clicking the first part goes back.

Item {
    id: root

    property string from:    ""
    property string current: ""

    signal backRequested()

    implicitHeight: row.implicitHeight

    RowLayout {
        id: row
        anchors { left: parent.left; leftMargin: 4; right: parent.right }
        spacing: 6

        Text {
            text:           "󰅁"
            font.family:    Theme.iconFont
            font.pixelSize: 14
            color:          backMouse.containsMouse ? Theme.fgMain : Theme.fgMuted
        }
        Text {
            Layout.maximumWidth: row.width / 2
            text:           root.from
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          backMouse.containsMouse ? Theme.fgMain : Theme.fgMuted
            Behavior on color { ColorAnimation { duration: 120 } }

            MouseArea {
                id: backMouse
                anchors { fill: parent; leftMargin: -22; margins: -4 }
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    root.backRequested()
            }
        }
        Text {
            text:           "󰅂"
            font.family:    Theme.iconFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }
        Text {
            Layout.fillWidth: true
            text:           root.current
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMain
        }
    }
}
