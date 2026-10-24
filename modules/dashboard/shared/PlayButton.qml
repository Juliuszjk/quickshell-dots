import QtQuick
import Quickshell.Services.Mpris
import "../../../theme.js" as Theme

// PlayButton — the media tile's round play/pause button. The icon flips at once on
// click (optimistic), and real MPRIS updates are ignored for a moment so the
// icon doesn't flicker back while the player catches up.

Rectangle {
    id: root

    property MprisPlayer player:    null
    property color       tint:      "white"   // background tint
    property color       iconColor: "white"

    readonly property bool uiPlaying: root._uiPlaying

    // ── OPTIMISTIC STATE ──────────────────────────────────────────────────────
    readonly property bool isPlaying: root.player ? root.player.isPlaying : false
    property bool _uiPlaying:     root.isPlaying
    property bool _pendingToggle: false

    onIsPlayingChanged: if (!root._pendingToggle) root._uiPlaying = root.isPlaying

    Timer {
        id:       pendingTimer
        interval: 1400
        onTriggered: root._pendingToggle = false
    }

    Connections {
        target: root.player
        function onPlaybackStateChanged() {
            if (!root._pendingToggle && root.player) root._uiPlaying = root.player.isPlaying
        }
    }

    // ── LOOK ──────────────────────────────────────────────────────────────────
    implicitWidth:  42
    implicitHeight: 42
    radius: 21
    color:  Qt.rgba(root.tint.r, root.tint.g, root.tint.b, playArea.containsMouse ? 0.20 : 0.12)
    Behavior on color { ColorAnimation { duration: 140 } }

    scale: playArea.pressed ? 0.90 : 1.0
    Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

    // Play icon (visible when paused)
    Text {
        anchors.centerIn: parent
        text:           "󰐊"
        font.family:    Theme.iconFont
        font.pixelSize: 22
        color:          root.iconColor
        opacity:        root._uiPlaying ? 0.0 : 1.0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    // Pause icon (visible when playing)
    Text {
        anchors.centerIn: parent
        text:           "󰏤"
        font.family:    Theme.iconFont
        font.pixelSize: 22
        color:          root.iconColor
        opacity:        root._uiPlaying ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    MouseArea {
        id:           playArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.togglePlaying()
    }

    // ── PUBLIC API ────────────────────────────────────────────────────────────
    function togglePlaying() {
        if (!root.player?.canTogglePlaying) return
        root._pendingToggle = true
        pendingTimer.restart()
        root._uiPlaying = !root._uiPlaying
        root.player.togglePlaying()
    }
}
