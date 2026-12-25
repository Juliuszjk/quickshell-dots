import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// TrayMenuRow — one entry of a tray menu or submenu: separator, or icon, text and
// an arrow when it has children.

Rectangle {
    id: root

    required property var modelData
    readonly property var  entry:       modelData
    readonly property bool isSeparator: entry?.isSeparator ?? false
    readonly property bool hasChildren: entry?.hasChildren ?? false

    signal activated()
    signal entered()

    Layout.fillWidth: true
    Layout.preferredHeight: isSeparator ? 1 : 32
    implicitWidth: isSeparator ? 0 : row.implicitWidth + 12
    color:   area.containsMouse && !isSeparator ? Theme.bgItemHover : "transparent"
    radius:  6
    visible: !!entry

    Rectangle {
        visible: root.isSeparator
        anchors.centerIn: parent
        width:  parent.width - 16
        height: 1
        color:  Theme.border
    }

    RowLayout {
        id: row
        anchors { fill: parent; margins: 6 }
        visible: !root.isSeparator
        spacing: 8

        Image {
            Layout.preferredWidth:  16
            Layout.preferredHeight: 16
            source:     root.entry?.icon ?? ""
            sourceSize: Qt.size(32, 32)
            visible:    root.entry?.icon ? true : false
        }
        Text {
            Layout.fillWidth: true
            Layout.maximumWidth: 360
            text:           root.entry?.text ?? ""
            color:          root.entry?.enabled ? Theme.fgMain : Theme.fgMuted
            font.family:    Theme.textFont
            font.pixelSize: 13
            elide:          Text.ElideRight
        }
        Text {
            visible:        root.hasChildren
            text:           "▶"
            color:          Theme.fgMuted
            font.family:    Theme.textFont
            font.pixelSize: 10
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled:   (root.entry?.enabled ?? false) && !root.isSeparator
        onClicked: if (!root.hasChildren) root.activated()
        onEntered: root.entered()
    }
}
