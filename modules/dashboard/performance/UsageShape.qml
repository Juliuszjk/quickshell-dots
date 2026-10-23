import QtQuick
import "../../../theme.js" as Theme
import "../../../components/widgets"

// UsageShape — scalloped blob behind a usage percentage, standing in for
// Caelestia's Material 3 shapes: more lobes as the load grows (4 below 40 %,
// 8 below 80 %, 12 above), with a short turn when the shape changes. Children
// are centred by the owner.

Item {
    id: root

    property real  usage: 0          // 0..1
    property color color: Qt.alpha(Theme.accent, 0.18)
    property int   implicitSize: 100

    readonly property int lobes: usage >= 0.8 ? 12 : usage >= 0.4 ? 8 : 4

    implicitWidth:  implicitSize
    implicitHeight: implicitSize

    ScallopShape {
        anchors.fill: parent
        lobes:     root.lobes
        amplitude: root.lobes <= 4 ? 0.08 : root.lobes <= 8 ? 0.06 : 0.05
        color:     root.color
        rotation:  root.lobes * 15
        Behavior on rotation { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    }
}
