import QtQuick
import "../../../../theme.js" as Theme
import "../../../../components" as Lib

// TimerRing — a timer's ring: one arc of the time left in the step, or for a
// sequence one arc per step, sized by its length. Steps already done stay
// full and dimmed, the current one shows what is left, later ones only their
// track. `step` -1 draws every step full (a preview of a draft).

Item {
    id: root

    property var   steps:     []
    property int   step:      0
    property real  frac:      1          // left of the current step, 1 → 0
    property real  thickness: 4
    property color tint:      Theme.accent
    property color track:     Qt.alpha(Theme.fgMain, 0.12)
    property int   size:      44

    readonly property bool seq:   steps.length > 1
    readonly property real total: steps.reduce((a, b) => a + b, 0)
    // Round caps reach thickness / 2 past each end: leave 3 px between them
    readonly property real gapDeg: (thickness + 3) / Math.max(1, (size - thickness) / 2) * 180 / Math.PI

    implicitWidth:  size
    implicitHeight: size

    Lib.CircularProgress {
        visible:      !root.seq
        anchors.fill: parent
        implicitSize: root.size
        thickness:    root.thickness
        gapAngle:     0
        value:        root.frac
        fgColour:     root.tint
        bgColour:     root.track
    }

    Repeater {
        model: root.seq ? root.steps : []
        delegate: Lib.CircularProgress {
            required property var modelData
            required property int index
            readonly property real before: root.steps.slice(0, index).reduce((a, b) => a + b, 0)

            anchors.fill: parent
            implicitSize: root.size
            thickness:    root.thickness
            gapAngle:     0
            startAngle:   -90 + 360 * before / root.total + root.gapDeg / 2
            sweepAngle:   Math.max(0.5, 360 * modelData / root.total - root.gapDeg)
            value:        root.step < 0 || index < root.step ? 1 : index === root.step ? root.frac : 0
            fgColour:     root.step >= 0 && index < root.step ? Qt.alpha(root.tint, 0.45) : root.tint
            bgColour:     root.track
        }
    }
}
