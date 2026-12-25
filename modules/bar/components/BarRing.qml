import QtQuick
import QtQuick.Shapes
import "../../../theme.js" as Theme

// BarRing — small progress ring with an icon inside, for the bar's chips and pills.

Item {
    id: root

    property real   value:      0   // 0–1
    property color  color:      Theme.accent
    property color  trackColor: Qt.alpha(Theme.fgMain, 0.15)
    property real   radius:     10
    property real   thickness:  2
    property string icon:       ""
    property int    iconSize:   11
    property alias  iconScale:  glyph.scale

    implicitWidth:  22
    implicitHeight: 22

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor:   "transparent"
            strokeColor: root.trackColor
            strokeWidth: root.thickness
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.radius;    radiusY: root.radius
                startAngle: 0
                sweepAngle: 360
            }
        }
        ShapePath {
            fillColor:   "transparent"
            strokeColor: root.color
            strokeWidth: root.thickness
            capStyle:    ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.radius;    radiusY: root.radius
                startAngle: -90
                sweepAngle: 360 * Math.max(0.005, root.value)
            }
        }
    }

    Text {
        id: glyph
        anchors.centerIn: parent
        text:           root.icon
        font.family:    Theme.iconFont
        font.pixelSize: root.iconSize
        color:          root.color
    }
}
