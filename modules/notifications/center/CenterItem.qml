import QtQuick
import QtQuick.Layouts
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc

// Item — single notification row inside the notification center.

Rectangle {
    id: root

    property int notifIndex: 0

    property var d: Svc.NotificationService.historyModel.count > notifIndex
        ? Svc.NotificationService.historyModel.get(notifIndex)
        : null

    signal dismissRequested()
    signal actionInvoked(int notifId, string actionId)

    radius:       11
    antialiasing: true
    implicitHeight: row.implicitHeight + 16
    color: itemHov.hovered ? Theme.bgItemHover : Theme.bgItem
    Behavior on color { ColorAnimation { duration: 110 } }

    Rectangle {
        anchors.left:           parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin:     4
        width:   4
        height:  4
        radius:  4 / 2
        color:   Theme.accent
        visible: root.d && !root.d.read
    }

    RowLayout {
        id: row
        anchors {
            top:    parent.top
            left:   parent.left
            right:  parent.right
            margins:    10
            topMargin:  9
        }
        spacing: 9

        Rectangle {
            width:  30
            height: 30
            radius: 8
            color:  Theme.subtleFill
            clip:   true
            Layout.alignment: Qt.AlignTop

            Image {
                id:       img
                anchors.fill: parent
                source:   root.d ? root.d.image : ""
                fillMode: Image.PreserveAspectCrop
                smooth:   true
                mipmap:   true
                visible:  source !== "" && status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                visible:        !img.visible
                text:           root.d ? Svc.NotificationService.appIconGlyph(root.d.app) : "󰋽"
                font.family:    Theme.iconFont
                font.pixelSize: 16
                color:          (root.d && root.d.urgency === 2) ? Theme.accentRed : Theme.accent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: root.d ? Svc.NotificationService.timeAgo(root.d.timeMs) : ""
                    property int _r: Svc.NotificationService.timeRefresh
                    font.family:    Theme.textFont
                    font.pixelSize: 9
                    color:          Theme.fgMuted
                    opacity:        0.45
                }
                Item { Layout.fillWidth: true }
            }

            Text {
                text:           root.d ? root.d.summary : ""
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    700
                color:          Theme.fgMain
                elide:          Text.ElideRight
                Layout.fillWidth: true
            }

            Text {
                visible:          root.d && root.d.body !== ""
                text:             root.d ? root.d.body : ""
                font.family:      Theme.textFont
                font.pixelSize:   12
                color:            Theme.fgMuted
                elide:            Text.ElideRight
                maximumLineCount: 2
                wrapMode:         Text.WordWrap
                Layout.fillWidth: true
            }

            Flow {
                property var acts: {
                    if (!root.d || !root.d.actions) return []
                    try { return JSON.parse(root.d.actions) } catch(e) { return [] }
                }
                visible:          acts.length > 0
                Layout.fillWidth: true
                spacing:          4
                topPadding:       2

                Repeater {
                    model: parent.acts
                    delegate: Rectangle {
                        readonly property int    actionNotifId: root.d ? root.d.notifId : 0
                        readonly property string actionId:      modelData.id
                        readonly property string actionLabel:   modelData.label

                        height: 22
                        width:  Math.min(actionLbl.implicitWidth + 14, 120)
                        radius: 6
                        color:  am.containsMouse
                                ? Qt.alpha(Theme.accent, 0.22)
                                : Qt.alpha(Theme.accent, 0.10)
                        Behavior on color { ColorAnimation { duration: 110 } }

                        scale: am.pressed ? 0.92 : 1.0
                        Behavior on scale {
                            SpringAnimation {
                                spring:  6
                                damping: 0.4
                                mass:    0.4
                                epsilon: 0.005
                            }
                        }

                        Text {
                            id:             actionLbl
                            anchors.centerIn: parent
                            text:           parent.actionLabel
                            font.family:    Theme.textFont
                            font.pixelSize: 11
                            font.weight:    600
                            color:          Theme.accent
                            elide:          Text.ElideRight
                        }

                        MouseArea {
                            id:           am
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape:  Qt.PointingHandCursor
                            onClicked:    root.actionInvoked(parent.actionNotifId, parent.actionId)
                        }
                    }
                }
            }
        }

        Rectangle {
            width:   18
            height:  18
            radius:  18 / 2
            color:   closeMouse.containsMouse ? Theme.subtleFillHover : "transparent"
            Layout.alignment: Qt.AlignTop
            Behavior on color { ColorAnimation { duration: 110 } }

            Text {
                anchors.centerIn: parent
                text:           "󰅖"
                font.family:    Theme.iconFont
                font.pixelSize: 10
                color:          Theme.fgMuted
                opacity:        closeMouse.containsMouse ? 0.9 : 0.3
                Behavior on opacity { NumberAnimation { duration: 110 } }
            }

            MouseArea {
                id:           closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    root.dismissRequested()
            }
        }
    }

    HoverHandler { id: itemHov }

    Timer {
        interval:  1200
        repeat:    false
        running:   root.visible && root.d && !root.d.read
        onTriggered: if (root.d) Svc.NotificationService.markRead(root.d.notifId)
    }
}
