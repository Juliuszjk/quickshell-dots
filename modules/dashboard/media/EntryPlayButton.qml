import QtQuick
import "../../../services" as Svc
import "../../../theme.js" as Theme

// EntryPlayButton — round play / pause button that pops in over a playlist, album
// or artist while `shown` (hovered).

Rectangle {
    id: root

    required property var entry
    property bool shown:    false
    property int  iconSize: 18

    readonly property bool containsMouse: area.containsMouse

    radius:  height / 2
    color:   Theme.accent
    opacity: shown ? 1 : 0
    scale:   shown ? (area.pressed ? 0.92 : 1) : 0.8
    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
    Behavior on scale   { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

    Text {
        anchors.centerIn: parent
        text:           Svc.SpotifyLibrary.isPlaying(root.entry) ? "󰏤" : "󰐊"
        font.family:    Theme.iconFont
        font.pixelSize: root.iconSize
        color:          Theme.fgOnAccent
    }
    // Left button only: a right click falls through to the menu below
    MouseArea {
        id: area
        anchors.fill: parent
        enabled:      root.shown
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    Svc.SpotifyLibrary.playOrToggle(root.entry)
    }
}
