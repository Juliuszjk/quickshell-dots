import QtQuick
import QtQuick.Shapes
import "../../theme.js" as Theme
import "../effects"

// CircularProgress — round gauge after Caelestia's: a track arc and a value arc
// with round caps and a small gap between them. Full circle by default; set
// startAngle / sweepAngle for an open gauge (e.g. -225 / 270). Content placed
// inside it is centred by the owner. value is 0..1 and eases on the Motion clock.

Item {
    id: root

    property real  value:       0
    property real  thickness:   8
    property real  startAngle:  -90    // degrees, 0 = three o'clock
    property real  sweepAngle:  360
    property real  gapAngle:    12     // between the value and the track ends
    property color fgColour:    Theme.accent
    property color bgColour:    Qt.alpha(Theme.accent, 0.18)
    property int   implicitSize: 100

    readonly property real clampedVal: isNaN(value) ? 0 : Math.max(0, Math.min(1, value))
    readonly property real shownVal: smooth.value
    SmoothedValue { id: smooth; target: root.clampedVal }

    implicitWidth:  implicitSize
    implicitHeight: implicitSize

    readonly property real _r:   (Math.min(width, height) - thickness) / 2
    readonly property real _gap: shownVal > 0 && shownVal < 1 ? gapAngle : 0
    readonly property real _bgSweep: sweepAngle * (1 - shownVal) - _gap * (sweepAngle < 360 ? 1 : 2)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // Track: what's left of the sweep after the value arc
        ShapePath {
            fillColor:   "transparent"
            strokeColor: root._bgSweep > 0.5 ? root.bgColour : "transparent"
            strokeWidth: root.thickness
            capStyle:    ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root._r;        radiusY: root._r
                startAngle: root.startAngle + root.sweepAngle * root.shownVal + root._gap
                sweepAngle: Math.max(0.01, root._bgSweep)
            }
        }

        ShapePath {
            fillColor:   "transparent"
            strokeColor: root.shownVal > 0 ? root.fgColour : "transparent"
            strokeWidth: root.thickness
            capStyle:    ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root._r;        radiusY: root._r
                startAngle: root.startAngle
                sweepAngle: root.sweepAngle * root.shownVal
            }
        }
    }
}
