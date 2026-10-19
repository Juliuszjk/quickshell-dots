import QtQuick
import QtQuick.Layouts
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc

// Header — notification center title bar with badge, clear-all, and DND toggle.

Item {
    id: root

    required property bool expanded
    signal expandToggled()

    implicitHeight: 30
    implicitWidth:  parent ? parent.width : 0

    RowLayout {
        anchors.fill: parent
        spacing: 6

        MouseArea {
            Layout.fillWidth: true
            implicitHeight:   30
            cursorShape:      Qt.PointingHandCursor
            onClicked: root.expandToggled()

            RowLayout {
                anchors.fill: parent
                spacing:      6

                Text {
                    text:           "Notifications"
                    font.family:    Theme.textFont
                    font.pixelSize: 15
                    font.weight:    600
                    color:          Theme.fgMain
                }

                Text {
                    text:           root.expanded ? "󰅃" : "󰅀"
                    font.family:    Theme.iconFont
                    font.pixelSize: 14
                    color:          Theme.fgMuted
                }

                Item { Layout.fillWidth: true }
            }
        }

        Rectangle {
            visible:        Svc.NotificationService.unreadCount > 0
            radius:         999
            color:          Theme.accent
            implicitHeight: 20
            implicitWidth:  badgeLbl.implicitWidth + 12
            Layout.alignment: Qt.AlignVCenter

            Text {
                id:             badgeLbl
                anchors.centerIn: parent
                text:           String(Svc.NotificationService.unreadCount)
                font.family:    Theme.textFont
                font.pixelSize: 11
                font.weight:    700
                color:          Theme.fgOnAccent
            }
        }

        Rectangle {
            visible:        Svc.NotificationService.historyModel.count > 0 && root.expanded
            radius:         10
            implicitHeight: 26
            implicitWidth:  52
            color:          Qt.alpha(Theme.accentRed, 0.10)
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                anchors.fill: parent
                radius:       parent.radius
                color:        Qt.alpha(Theme.accentRed, 0.12)
                opacity:      clearM.containsMouse ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            Text {
                anchors.centerIn: parent
                text:           "Clear"
                font.family:    Theme.textFont
                font.pixelSize: 12
                font.weight:    700
                color:          Theme.accentRed
            }

            scale: clearM.pressed ? 0.93 : 1.0
            Behavior on scale {
                SpringAnimation {
                    spring:  5
                    damping: 0.4
                    mass:    0.4
                    epsilon: 0.005
                }
            }

            MouseArea {
                id:           clearM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    Svc.NotificationService.clearHistory()
            }
        }

        Rectangle {
            radius:         10
            implicitHeight: 26
            implicitWidth:  dndRow.implicitWidth + 14
            color:          Svc.NotificationService.dnd
                            ? Qt.alpha(Theme.accentRed, 0.18)
                            : Qt.alpha(Theme.subtleFill, 0.5)
            Layout.alignment: Qt.AlignVCenter
            Behavior on color { ColorAnimation { duration: 160 } }

            Rectangle {
                anchors.fill: parent
                radius:       parent.radius
                color:        Qt.alpha(Theme.fgMain, 0.07)
                opacity:      dndM.containsMouse ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            RowLayout {
                id:               dndRow
                anchors.centerIn: parent
                spacing:          4

                Text {
                    text:           Svc.NotificationService.dnd ? "󰂛" : "󰂚"
                    font.family:    Theme.iconFont
                    font.pixelSize: 13
                    color:          Svc.NotificationService.dnd ? Theme.accentRed : Theme.fgMuted
                    Behavior on color { ColorAnimation { duration: 160 } }
                }
                Text {
                    text:           "DND"
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                    font.weight:    700
                    color:          Svc.NotificationService.dnd ? Theme.accentRed : Theme.fgMuted
                    Behavior on color { ColorAnimation { duration: 160 } }
                }
            }

            scale: dndM.pressed ? 0.93 : 1.0
            Behavior on scale {
                SpringAnimation {
                    spring:  5
                    damping: 0.4
                    mass:    0.4
                    epsilon: 0.005
                }
            }

            MouseArea {
                id:           dndM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    Svc.NotificationService.dnd = !Svc.NotificationService.dnd
            }
        }
    }
}
