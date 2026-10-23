import QtQuick
import QtQuick.Shapes
import "../../utils"

// WavyProgress — progress bar where the filled portion is a moving sine wave.
// Layout: [~~wave~~·····gap·····———track———]
//   Left of value × width: the wave (clipped to the filled part)
//   Gap:                   small breathing room between wave tip and track
//   Right of gap:          flat track line
//
// The wave is built once and only slides sideways (one wavelength, then wraps),
// so animating it costs a transform per tick instead of redrawing a Canvas.
// active: false flattens it. value is clamped to 0..1.

Item {
    id: root

    // ── STATE & PROPERTIES ────────────────────────────────────────────────────
    property real  value:      0.55   // progress 0..1
    property bool  active:     false  // move the wave; flat when false

    property color color:      Qt.rgba(1, 1, 1, 0.65)
    property color trackColor: Qt.rgba(1, 1, 1, 0.18)

    property real  amplitude:  3
    property real  frequency:  0.15   // radians per px
    property real  lineWidth:  3
    property int   fps:        24     // speed reference: phase steps per second
    property real  speed:      1.0
    property real  gap:        10

    implicitHeight: 12
    implicitWidth:  200

    function clamp01(x) { return Math.max(0, Math.min(1, x)) }

    readonly property real wavelength: 2 * Math.PI / Math.max(0.01, frequency)
    readonly property real fillW:      width * clamp01(value)
    readonly property real midY:       height / 2

    // Flattens to a straight line while inactive; the path is rebuilt only
    // during this short transition
    property real shownAmp: active ? amplitude : 0
    Behavior on shownAmp { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    // Sliding offset in px, 0..wavelength
    property real offset: 0

    // ── ANIMATION ─────────────────────────────────────────────────────────────
    // Steps on the shared Motion clock, so it redraws in the same frames as the
    // other animations instead of on its own timer
    readonly property bool ticking: root.active && root.visible
    onTickingChanged:        ticking ? Motion.acquire() : Motion.release()
    Component.onCompleted:   if (ticking) Motion.acquire()
    Component.onDestruction: if (ticking) Motion.release()

    Connections {
        target:  Motion
        enabled: root.ticking
        function onTick(dt) {
            root.offset = (root.offset + dt * root.fps * 0.22 * root.speed / root.frequency) % root.wavelength
        }
    }

    // ── RIGHT TRACK (flat line after the gap) ─────────────────────────────────
    Rectangle {
        readonly property real start: Math.min(root.width, root.fillW + root.gap)
        x:       start
        y:       root.midY - height / 2
        width:   Math.max(0, root.width - start)
        height:  root.lineWidth
        radius:  height / 2
        color:   root.trackColor
        visible: width > 1
    }

    // ── LEFT WAVE (clipped to the filled part) ────────────────────────────────
    Item {
        width:   root.fillW
        height:  root.height
        clip:    true
        visible: root.fillW > 2

        Shape {
            id: wave
            x:      -root.wavelength + root.offset
            width:  root.width + root.wavelength * 2
            height: root.height
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor:   "transparent"
                strokeColor: root.color
                strokeWidth: root.lineWidth
                capStyle:    ShapePath.RoundCap
                joinStyle:   ShapePath.RoundJoin

                PathPolyline {
                    path: {
                        const pts  = []
                        const step = 2
                        for (let x = 0; x <= wave.width; x += step)
                            pts.push(Qt.point(x, root.midY + Math.sin(x * root.frequency) * root.shownAmp))
                        return pts
                    }
                }
            }
        }
    }
}
