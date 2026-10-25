import QtQuick
import "../../utils"

// SmoothedValue — `value` eases towards `target` on the shared Motion clock,
// an exponential approach that reads like OutCubic over `duration`. Stands in
// for `Behavior on x { NumberAnimation }` on values that change all the time
// (gauges, graph scales, lyrics): a NumberAnimation steps at the monitor's
// refresh rate (240 Hz here) and redraws its window that often, this one at
// Motion.fps, holding the clock only while it moves. The first target is taken
// as is, and jump() skips the easing (a new track, a reset view).
//
//   readonly property real shown: smooth.value
//   Lib.SmoothedValue { id: smooth; target: root.value }

QtObject {
    id: root

    property real target:   0
    property int  duration: 400     // ms until it's within 1 % of a jump
    property real epsilon:  0.001   // snaps to the target once this close

    property real value: 0

    property bool _ready:  false
    property bool _moving: false
    function _stop() { if (_moving) { _moving = false; Motion.release() } }
    function jump()  { value = target; _stop() }

    onTargetChanged: {
        if (!_ready) return
        if (Math.abs(target - value) <= epsilon) { value = target; return }
        if (!_moving) { _moving = true; Motion.acquire() }
    }
    Component.onCompleted:   { value = target; _ready = true }
    Component.onDestruction: _stop()

    property Connections _tick: Connections {
        target:  Motion
        enabled: root._moving
        function onTick(dt) {
            // 1 % left after `duration`: e^(-4.6) ≈ 0.01
            const k = 1 - Math.exp(-dt * 4.6 * 1000 / Math.max(1, root.duration))
            const next = root.value + (root.target - root.value) * k
            if (Math.abs(root.target - next) <= root.epsilon) { root.value = root.target; root._stop() }
            else root.value = next
        }
    }
}
