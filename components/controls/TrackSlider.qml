import QtQuick
import "../../theme.js" as Theme

// TrackSlider — thin track with a filled part and a round thumb. The track and
// thumb grow while dragging. Controlled: `value` is set by the owner, user input
// (drag, click, mouse wheel) only emits moved(newValue).

Item {
    id: root

    property real  value:    0
    property real  from:     0
    property real  to:       100
    property real  stepSize: 1
    property real  wheelStep: stepSize

    property color fillColor:  Theme.accent
    property color trackColor: Qt.darker(Theme.bgCard, 1.3)
    property bool  gradient:   false   // darker → lighter fill

    // Sizes at rest / while dragging
    property real trackHeight:       10
    property real trackHeightActive: 20
    property real thumbSize:         12
    property real thumbSizeActive:   16
    property real dotSize:           5

    readonly property bool dragging: mouse.pressed

    signal moved(real value)
    signal dragStarted()
    signal dragEnded()

    implicitHeight: Math.max(trackHeightActive, thumbSizeActive)

    function _clamp(v)   { return Math.max(root.from, Math.min(root.to, v)) }
    function _snap(v)    { return root.stepSize > 0 ? Math.round(v / root.stepSize) * root.stepSize : v }
    function _valueAt(x) { return root._clamp(root._snap(root.from + (x / track.width) * (root.to - root.from))) }

    // ── TRACK ─────────────────────────────────────────────────────────────────
    Rectangle {
        id: track
        width:  parent.width
        height: root.dragging ? root.trackHeightActive : root.trackHeight
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        color:  root.trackColor
        Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
    }

    // ── FILL + THUMB ──────────────────────────────────────────────────────────
    Rectangle {
        readonly property real frac: Math.max(0, Math.min(1, (root.value - root.from) / Math.max(1e-9, root.to - root.from)))

        height: track.height
        width:  Math.max(track.radius * 2, track.width * frac)
        radius: track.radius
        anchors.verticalCenter: track.verticalCenter
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: root.gradient ? Qt.darker(root.fillColor, 1.15)  : root.fillColor }
            GradientStop { position: 1.0; color: root.gradient ? Qt.lighter(root.fillColor, 1.25) : root.fillColor }
        }
        Behavior on width { NumberAnimation { duration: root.dragging ? 0 : 80; easing.type: Easing.OutQuad } }

        Rectangle {
            width:  root.dragging ? root.thumbSizeActive : root.thumbSize
            height: width
            radius: width / 2
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            color:  Qt.lighter(root.fillColor, 1.4)
            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

            Rectangle {
                width:  root.dotSize
                height: width
                radius: width / 2
                anchors.centerIn: parent
                color:   "white"
                opacity: 0.75
            }
        }
    }

    // ── INPUT ─────────────────────────────────────────────────────────────────
    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        preventStealing: true   // keep the drag inside flickable lists

        onPressed:         m => { root.dragStarted(); root.moved(root._valueAt(m.x)) }
        onPositionChanged: m => { if (pressed) root.moved(root._valueAt(m.x)) }
        onReleased:        root.dragEnded()
        onCanceled:        root.dragEnded()
        onWheel:           w => root.moved(root._clamp(root.value + (w.angleDelta.y > 0 ? root.wheelStep : -root.wheelStep)))
    }
}
