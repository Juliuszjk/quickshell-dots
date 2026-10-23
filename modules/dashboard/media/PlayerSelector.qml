import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme

// PlayerSelector — pill naming the Media tab's player; a click unfolds the list
// of MPRIS players above it (Caelestia's split button). Picking one pins it in
// Svc.Media.manualActive.

Item {
    id: root

    property bool open: false

    implicitHeight: 40
    implicitWidth:  pillRow.implicitWidth + 32

    Rectangle {
        anchors.fill: parent
        radius:  height / 2
        color:   pillMouse.containsMouse || root.open ? Qt.alpha(Theme.accentBlue, 0.26) : Qt.alpha(Theme.accentBlue, 0.16)
        opacity: Svc.Media.players.length > 0 ? 1 : 0.5
        Behavior on color { ColorAnimation { duration: 150 } }

        RowLayout {
            id: pillRow
            anchors.centerIn: parent
            spacing: 8

            Text {
                text:           Svc.Media.players.length > 0 ? "󰎆" : "󰝛"
                font.family:    Theme.iconFont
                font.pixelSize: 16
                color:          Theme.accent
            }
            Text {
                Layout.maximumWidth: root.width - 80
                text:           Svc.Media.players.length > 0 ? Svc.Media.identity(Svc.Media.active) : "No players"
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    600
                color:          Theme.fgMain
            }
            Text {
                text:           root.open ? "󰅃" : "󰅀"
                font.family:    Theme.iconFont
                font.pixelSize: 16
                color:          Theme.fgMuted
            }
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            enabled:      Svc.Media.players.length > 0
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    root.open = !root.open
        }
    }

    // ── MENU ──────────────────────────────────────────────────────────────────
    Rectangle {
        anchors { bottom: parent.top; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
        width:   Math.max(parent.width, menu.implicitWidth + 12)
        height:  menu.implicitHeight + 12
        radius:  Theme.radiusInner
        color:   Theme.bgItem
        visible: opacity > 0
        opacity: root.open ? 1 : 0
        scale:   root.open ? 1 : 0.95
        transformOrigin: Item.Bottom
        Behavior on opacity { NumberAnimation { duration: 150 } }
        Behavior on scale   { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Column {
            id: menu
            anchors.centerIn: parent
            width: parent.width - 12

            Repeater {
                model: Svc.Media.players

                Rectangle {
                    required property var modelData
                    readonly property bool current: modelData === Svc.Media.active

                    width:  menu.width
                    height: 34
                    radius: 10
                    color:  itemMouse.containsMouse ? Theme.bgItemHover : "transparent"

                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        spacing: 8
                        Text {
                            Layout.preferredWidth: 16
                            text:           parent.parent.current ? "󰄬" : ""
                            font.family:    Theme.iconFont
                            font.pixelSize: 14
                            color:          Theme.accent
                        }
                        Text {
                            Layout.fillWidth: true
                            text:           Svc.Media.identity(parent.parent.modelData)
                                          + (parent.parent.modelData.isPlaying ? "  ·  playing" : "")
                            elide:          Text.ElideRight
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            color:          Theme.fgMain
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape:  Qt.PointingHandCursor
                        onClicked: {
                            Svc.Media.manualActive = parent.modelData
                            root.open = false
                        }
                    }
                }
            }
        }
    }
}
