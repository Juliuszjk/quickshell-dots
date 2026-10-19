import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// EmptyState — shown when the notification history is empty.

Item {
    id: root

    implicitHeight: 52
    implicitWidth:  parent ? parent.width : 0

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 4

        Text {
            text:           "󰂚"
            font.family:    Theme.iconFont
            font.pixelSize: 22
            color:          Theme.fgMuted
            opacity:        0.3
            Layout.alignment: Qt.AlignHCenter
        }
        Text {
            text:           "No notifications"
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.italic:    true
            color:          Theme.fgMuted
            opacity:        0.4
            Layout.alignment: Qt.AlignHCenter
        }
    }
}
