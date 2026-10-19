import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../../../theme.js" as Theme

// Floating notification popup card.
// Dismisses automatically after a timeout; hovering pauses the timer.
// Critical notifications (urgency 2) use a red accent and a longer timeout.

Item {
    id: root

    // ── PROPS ─────────────────────────────────────────────────────────────────
    property int    notifId:         0
    property string snapApp:         ""
    property string snapSummary:     ""
    property string snapBody:        ""
    property int    snapUrgency:     1
    property string snapImage:       ""
    property string snapActionsJson: "[]"

    // Pre-parsed action list — falls back to empty array on malformed JSON
    property var parsedActions: {
        try { return JSON.parse(snapActionsJson) } catch(e) { return [] }
    }

    readonly property bool isCritical: snapUrgency === 2

    implicitHeight: card.implicitHeight

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int dismissNormal:   5000   // auto-dismiss delay for normal notifications (ms)
    readonly property int dismissCritical: 10000  // auto-dismiss delay for critical notifications (ms)


    // ── DISMISS TIMER ─────────────────────────────────────────────────────────
    Timer {
        id:       dismissTimer
        interval: root.isCritical ? root.dismissCritical : root.dismissNormal
        running:  root.notifId > 0
        repeat:   false
        // NotificationService is a global singleton exposed by shell.qml
        onTriggered: NotificationService.dismissPopup(root.notifId)
    }

    // Pause timer while the user hovers over the card
    HoverHandler {
        onHoveredChanged: hovered ? dismissTimer.stop() : dismissTimer.restart()
    }

    // ── CARD ──────────────────────────────────────────────────────────────────
    Rectangle {
        id: card
        width:         parent.width
        implicitHeight: innerCol.implicitHeight + 30
        radius:        16
        antialiasing:  true
        color:         Theme.bgCard
        border.width:  1
        border.color:  root.isCritical
                       ? Qt.alpha(Theme.accentRed, 0.55)
                       : Qt.alpha(Theme.fgMain, 0.08)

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

            // ── HEADER ROW: icon badge + text + dismiss button ─────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 11

                // App icon badge
                Rectangle {
                    width:  42
                    height: 42
                    radius: Theme.radiusInner
                    clip:   true
                    color:        root.isCritical
                                  ? Qt.alpha(Theme.accentRed, 0.15)
                                  : Qt.alpha(Theme.accent, 0.15)
                    border.width: root.isCritical ? 1 : 0
                    border.color: Theme.accentRed
                    Layout.alignment: Qt.AlignTop

                    // App image (tinted via ColorOverlay)
                    Image {
                        id: notifImg
                        anchors { fill: parent; margins: 6 }
                        source:   root.snapImage
                        fillMode: Image.PreserveAspectCrop
                        smooth:   true
                        mipmap:   true
                        visible:  false
                    }
                    ColorOverlay {
                        anchors.fill: notifImg
                        source:  notifImg
                        color:   root.isCritical ? Theme.accentRed : Theme.accent
                        visible: root.snapImage !== "" && notifImg.status === Image.Ready
                    }

                    // Fallback glyph when no image is available
                    Text {
                        anchors.centerIn: parent
                        visible:        root.snapImage === "" || notifImg.status !== Image.Ready
                        text:           NotificationService.appIconGlyph(root.snapApp)
                        font.family:    Theme.iconFont
                        font.pixelSize: 22
                        color:          root.isCritical ? Theme.accentRed : Theme.accent
                    }
                }

                // App name / summary / body
                ColumnLayout {
                    Layout.fillWidth:   true
                    Layout.alignment:   Qt.AlignVCenter
                    spacing: 3

                    Text {
                        visible:        root.snapApp !== ""
                        text:           root.snapApp.toUpperCase()
                        font.family:    Theme.textFont
                        font.pixelSize: 9
                        font.weight:    700
                        color:          Theme.accent
                        opacity:        0.8
                        elide:          Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text:           root.snapSummary
                        font.family:    Theme.textFont
                        font.pixelSize: 13
                        font.weight:    800
                        color:          Theme.fgMain
                        wrapMode:       Text.WordWrap
                        elide:          Text.ElideRight
                        maximumLineCount: 2
                        Layout.fillWidth: true
                    }
                    Text {
                        visible:        root.snapBody !== ""
                        text:           root.snapBody
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        color:          Qt.alpha(Theme.fgMain, 0.6)
                        wrapMode:       Text.WordWrap
                        elide:          Text.ElideRight
                        maximumLineCount: 3
                        Layout.fillWidth: true
                    }
                }

                // Dismiss (×) button
                Rectangle {
                    width:  20
                    height: 20
                    radius: 999
                    Layout.alignment: Qt.AlignTop
                    color: xMouse.containsMouse ? Theme.subtleFillHover : "transparent"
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
                        onClicked:    NotificationService.dismissPopup(root.notifId)
                    }
                }
            }

            // ── ACTION BUTTONS ────────────────────────────────────────────────
            Flow {
                visible:          root.parsedActions.length > 0
                Layout.fillWidth: true
                spacing:          5

                Repeater {
                    model: root.parsedActions

                    delegate: Rectangle {
                        // Cache modelData fields — delegates can be recycled
                        readonly property string actionId:    modelData.id
                        readonly property string actionLabel: modelData.label
                        readonly property int    actionNotifId: root.notifId

                        height: 28
                        width:  Math.min(actionLabel_text.implicitWidth + 18, 140)
                        radius: 8
                        color:  aMouse.containsMouse
                                ? Qt.alpha(Theme.accent, 0.30)
                                : Qt.alpha(Theme.accent, 0.13)
                        Behavior on color { ColorAnimation { duration: 100 } }

                        scale: aMouse.pressed ? 0.92 : 1.0
                        Behavior on scale {
                            SpringAnimation { spring: 6; damping: 0.4; mass: 0.4; epsilon: 0.005 }
                        }

                        Text {
                            id:             actionLabel_text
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
                                NotificationService.invokeAction(parent.actionNotifId, parent.actionId)
                                NotificationService.dismissPopup(parent.actionNotifId)
                            }
                        }
                    }
                }
            }
        }
    }
}
