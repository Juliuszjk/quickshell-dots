import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc

// Notification — single popup toast card.
// Auto-dismisses after hideNormal/hideCritical ms; timer pauses on hover.

Item {
    id: root

    readonly property int  dismissNormal:   5000
    readonly property int  dismissCritical: 10000
    readonly property var  exemptApps: ["messenger", "discord", "vesktop", "kde connect", "kdeconnect"]

    property int    notifId:         0
    property string snapApp:         ""
    property string snapSummary:     ""
    property string snapBody:        ""
    property int    snapUrgency:     1
    property string snapImage:       ""
    property string snapActionsJson: "[]"

    property var parsedActions: {
        try { return JSON.parse(snapActionsJson) } catch(e) { return [] }
    }

    readonly property bool isIconExempt: {
        const appName = String(root.snapApp).toLowerCase()
        return root.exemptApps.some(app => appName.includes(app))
    }

    implicitHeight: card.implicitHeight

    Timer {
        id:       dismissTimer
        interval: root.snapUrgency === 2 ? root.dismissCritical : root.dismissNormal
        running:  root.notifId > 0
        repeat:   false
        onTriggered: Svc.NotificationService.dismissPopup(root.notifId)
    }

    HoverHandler {
        onHoveredChanged: {
            if (hovered) dismissTimer.stop()
            else         dismissTimer.restart()
        }
    }

    Rectangle {
        id:             card
        width:          parent.width
        implicitHeight: innerCol.implicitHeight + 30
        radius:         16
        antialiasing:   true
        color:          Theme.bgCard
        border.width:   1
        border.color:   root.snapUrgency === 2
                        ? Qt.alpha(Theme.accentRed, 0.55)
                        : Qt.alpha(Theme.fgMain,    0.08)

        ColumnLayout {
            id: innerCol
            anchors {
                top:    parent.top
                left:   parent.left
                right:  parent.right
                margins:    13
                topMargin:  15
            }
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 11

                Rectangle {
                    width:   42
                    height:  42
                    radius:  Theme.radiusInner
                    color:   root.snapUrgency === 2
                             ? Qt.alpha(Theme.accentRed, 0.15)
                             : Qt.alpha(Theme.accent,    0.15)
                    border.width: root.snapUrgency === 2 ? 1 : 0
                    border.color: Theme.accentRed
                    clip:    true
                    Layout.alignment: Qt.AlignTop

                    Image {
                        id:           notifImg
                        anchors { fill: parent; margins: 4 }
                        source:       root.snapImage
                        fillMode:     Image.PreserveAspectFit
                        smooth:       true
                        mipmap:       true
                        sourceSize:   Qt.size(64, 64)
                        visible:      root.snapImage !== "" && notifImg.status === Image.Ready && root.isIconExempt
                        layer.enabled: true
                    }

                    ColorOverlay {
                        anchors.fill: notifImg
                        source:       notifImg
                        color:        root.snapUrgency === 2 ? Theme.accentRed : Theme.accent
                        visible:      root.snapImage !== "" && notifImg.status === Image.Ready && !root.isIconExempt
                        cached:       true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible:          root.snapImage === "" || notifImg.status !== Image.Ready
                        text:             Svc.NotificationService.appIconGlyph(root.snapApp)
                        font.family:      Theme.iconFont
                        font.pixelSize:   22
                        color:            root.snapUrgency === 2 ? Theme.accentRed : Theme.accent
                    }
                }

                ColumnLayout {
                    Layout.fillWidth:  true
                    Layout.alignment:  Qt.AlignVCenter
                    spacing: 3

                    Text {
                        visible:          root.snapApp !== ""
                        text:             root.snapApp.toUpperCase()
                        font.family:      Theme.textFont
                        font.pixelSize:   9
                        font.weight:      700
                        color:            Theme.accent
                        opacity:          0.8
                        elide:            Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text:             root.snapSummary
                        font.family:      Theme.textFont
                        font.pixelSize:   13
                        font.weight:      800
                        color:            Theme.fgMain
                        wrapMode:         Text.WordWrap
                        elide:            Text.ElideRight
                        maximumLineCount: 2
                        Layout.fillWidth: true
                    }
                    Text {
                        visible:          root.snapBody !== ""
                        text:             root.snapBody
                        font.family:      Theme.textFont
                        font.pixelSize:   12
                        color:            Qt.alpha(Theme.fgMain, 0.6)
                        wrapMode:         Text.WordWrap
                        elide:            Text.ElideRight
                        maximumLineCount: 3
                        Layout.fillWidth: true
                    }
                }

                Rectangle {
                    width:   20
                    height:  20
                    radius:  20 / 2
                    color:   xMouse.containsMouse ? Theme.subtleFillHover : "transparent"
                    Layout.alignment: Qt.AlignTop
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text:           "󰅖"
                        font.family:    Theme.iconFont
                        font.pixelSize: 11
                        color:          Theme.fgMuted
                    }
                    MouseArea {
                        id:           xMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape:  Qt.PointingHandCursor
                        onClicked:    Svc.NotificationService.dismissPopup(root.notifId)
                    }
                }
            }

            Flow {
                visible:          root.parsedActions.length > 0
                Layout.fillWidth: true
                spacing:          5

                Repeater {
                    model: root.parsedActions
                    delegate: Rectangle {
                        readonly property string actionId:      modelData.id
                        readonly property string actionLabel:   modelData.label
                        readonly property int    actionNotifId: root.notifId

                        height: 28
                        width:  Math.min(aLbl.implicitWidth + 18, 140)
                        radius: 8
                        color:  aMouse.containsMouse
                                ? Qt.alpha(Theme.accent, 0.30)
                                : Qt.alpha(Theme.accent, 0.13)
                        Behavior on color { ColorAnimation { duration: 100 } }

                        scale: aMouse.pressed ? 0.92 : 1.0
                        Behavior on scale {
                            SpringAnimation {
                                spring:  6
                                damping: 0.4
                                mass:    0.4
                                epsilon: 0.005
                            }
                        }

                        Text {
                            id:             aLbl
                            anchors.centerIn: parent
                            text:           parent.actionLabel
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            font.weight:    700
                            color:          Theme.accent
                            elide:          Text.ElideRight
                        }

                        MouseArea {
                            id:           aMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape:  Qt.PointingHandCursor
                            onClicked: {
                                Svc.NotificationService.invokeAction(parent.actionNotifId, parent.actionId)
                                Svc.NotificationService.dismissPopup(parent.actionNotifId)
                            }
                        }
                    }
                }
            }
        }
    }
}
