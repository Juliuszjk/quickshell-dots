import QtQuick
import Quickshell.Services.Mpris
import "../../../components" as Lib
import "../../../services" as Svc

// SeekBar — wavy progress line with a position handle, used by the Dashboard's
// media tile and the Media tab. Dragging it previews the new position and seeks on
// release. The wave moves only while playing and not dragging; `wave: false` keeps
// it a flat, thicker line (the Media tab). While it exists it keeps Svc.Media
// polling the player's position.

Item {
    id: root

    property MprisPlayer player:   null
    property real        length:   0       // track length (s)
    property real        position: 0       // current position (s)
    property bool        playing:  false
    property color       color:    "white"
    property bool        wave:     true

    readonly property var wavyParams: ({
        fps:       24,
        speed:     1.0,
        amplitude: 2.5,
        frequency: 0.15,
        lineWidth: 2.5,
        gap:       6
    })

    Component.onCompleted:   Svc.Media.acquirePosition()
    Component.onDestruction: Svc.Media.releasePosition()

    // ── STATE ─────────────────────────────────────────────────────────────────
    readonly property bool hasLength: root.length > 0.5
    property bool isSeeking: false   // true while the user drags
    property real seekPos:   0       // candidate position during the drag (s)

    readonly property real frac: root.hasLength
                                 ? (root.isSeeking ? root.seekPos : root.position) / root.length
                                 : 0

    // ── HANDLE ────────────────────────────────────────────────────────────────
    Rectangle {
        width:   root.wave ? 2 : 4
        height:  (root.isSeeking ? 14 : 10) + (root.wave ? 0 : 4)
        radius:  width / 2
        color:   root.color
        opacity: root.hasLength ? 1.0 : 0.0
        Behavior on height  { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: 150 } }

        x: Math.max(0, Math.min(parent.width - width, root.frac * parent.width - width / 2))
        anchors.verticalCenter: parent.verticalCenter
        z: 2
    }

    // ── WAVE ──────────────────────────────────────────────────────────────────
    Lib.WavyProgress {
        anchors.centerIn: parent
        width:      parent.width
        height:     10
        value:      root.frac
        active:     root.wave && root.playing && root.visible && !root.isSeeking
        color:      root.isSeeking ? Qt.rgba(root.color.r, root.color.g, root.color.b, 0.7) : root.color
        trackColor: Qt.rgba(1, 1, 1, 0.15)
        fps:        root.wavyParams.fps
        speed:      root.wavyParams.speed
        amplitude:  root.wavyParams.amplitude
        frequency:  root.wavyParams.frequency
        lineWidth:  root.wave ? root.wavyParams.lineWidth : 4
        gap:        root.wave ? root.wavyParams.gap : 0
    }

    // ── DRAG TO SEEK ──────────────────────────────────────────────────────────
    MouseArea {
        anchors.fill: parent
        enabled:      root.hasLength && (root.player?.canSeek ?? false)
        cursorShape:  Qt.PointingHandCursor
        hoverEnabled: true

        // Clamp to [0, length]
        function posFromMouse(mx) {
            return Math.max(0, Math.min(root.length, (mx / width) * root.length))
        }

        onPressed: (e) => {
            root.isSeeking = true
            root.seekPos   = posFromMouse(e.x)
        }
        onPositionChanged: (e) => {
            if (root.isSeeking) root.seekPos = posFromMouse(e.x)
        }
        onReleased: (e) => {
            if (root.hasLength && root.player?.canSeek) root.player.position = root.seekPos
            root.isSeeking = false
        }
        onCanceled: root.isSeeking = false
    }
}
