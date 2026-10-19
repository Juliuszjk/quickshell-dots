import QtQuick
import "../../theme.js" as Theme

// Toggle — Material 3 style switch. The thumb grows when checked.
// Controlled: it never flips `checked` itself, it only emits toggled() and the
// owner updates its state (usually a service property).
// Set compact: true inside dense bar menus. `enabled: false` dims it.

Item {
    id: root

    property bool checked: false
    property bool compact: false

    signal toggled()

    implicitWidth:  compact ? 40 : 46
    implicitHeight: compact ? 20 : 24
    opacity:        enabled ? 1.0 : 0.4

    // ── TRACK ─────────────────────────────────────────────────────────────────
    Rectangle {
        id: track
        anchors.fill: parent
        radius:       height / 2
        color:        root.checked ? Theme.accent : Theme.bgItem
        border.width: root.checked ? 0 : 1
        border.color: Theme.border
        scale:        mouse.pressed ? 0.94 : 1.0
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        // ── THUMB ─────────────────────────────────────────────────────────────
        Rectangle {
            readonly property real inset: root.checked ? 2 : 4
            width:  track.height - inset * 2
            height: width
            radius: width / 2
            y:      inset
            x:      root.checked ? track.width - width - inset : inset
            color:  root.checked ? Theme.fgOnAccent : Theme.fgMuted
            Behavior on x     { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on y     { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation  { duration: 150 } }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.toggled()
    }
}
