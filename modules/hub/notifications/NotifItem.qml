import QtQuick
import QtQuick.Layouts
import "../../../components" as Lib
import "../../../theme.js" as Theme
import "../../notifications" as Notif

// Single notification row used inside the notification center list.
// Emits clicked() when the user taps the item.

Rectangle {
    id: root

    // ── PROPS ─────────────────────────────────────────────────────────────────
    property int    nId:     0
    property string app:     "SYSTEM"
    property string summary: "Notification"
    property string body:    ""

    signal clicked()

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool hovered: false
    property bool pressed: false

    // ── APPEARANCE ────────────────────────────────────────────────────────────
    radius:       22
    antialiasing: true
    color:        hovered ? Theme.bgItemHover : Theme.bgItem
    Behavior on color { ColorAnimation { duration: 140 } }

    scale: pressed ? 0.985 : (hovered ? 1.01 : 1.0)
    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    // Hover sheen overlay
    Rectangle {
        anchors.fill: parent
        radius:  parent.radius
        color:   Theme.subtleFillHover
        opacity: root.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }

    Lib.Ripple { id: ripple; rippleColor: Theme.hoverSpotlight }

    // ── CONTENT ───────────────────────────────────────────────────────────────
    RowLayout {
        anchors { fill: parent; margins: 12 }
        spacing: 10

        // App icon badge
        Rectangle {
            width:  38
            height: 38
            radius: Theme.radiusInner
            color:  Qt.alpha(Theme.accent, 0.15)
            Layout.alignment: Qt.AlignVCenter

            Text {
                anchors.centerIn: parent
                text:           NotificationService.appIconGlyph(root.app)
                font.family:    Theme.iconFont
                font.pixelSize: 19
                font.weight:    800
                color:          Theme.accent
            }
        }

        // App name / summary / body
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                text:           String(root.app).toUpperCase()
                font.family:    Theme.textFont
                font.pixelSize: 9
                font.weight:    700
                color:          Qt.alpha(Theme.accent, 0.8)
                elide:          Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text:           root.summary
                font.family:    Theme.textFont
                font.pixelSize: 14
                font.weight:    700
                color:          Theme.fgMain
                elide:          Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                visible:        root.body
                text:           root.body
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    300
                color:          Theme.fgMuted
                elide:          Text.ElideRight
                Layout.fillWidth: true
            }
        }
    }

    // ── INPUT ─────────────────────────────────────────────────────────────────
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onEntered:  root.hovered = true
        onExited:   root.hovered = false
        onPressed:  { root.pressed = true; ripple.burst(mouse.x, mouse.y) }
        onReleased: root.pressed = false
        onClicked:  root.clicked()
    }
}
