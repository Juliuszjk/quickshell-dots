pragma Singleton
import QtQuick
import Quickshell

// Motion — one shared 20 fps clock for continuous animations (the wavy seek bar,
// the Media tab's turning cover and drifting shapes, cava bars, SmoothedValue).
// Separate timers drift out of phase and each forces its own frame (~50 frames/s
// for three of them), so everything steps on this tick and a window redraws at
// most 20 times a second. Every frame of the Dashboard drawer costs about 0.3 %
// of a core in qs and as much in Hyprland (blur), so 20 rather than 30 fps.
// Users call acquire() while they animate and release() after; the clock runs
// only while someone holds it. tick(dt) passes seconds since the last.

Singleton {
    id: root

    readonly property int fps: 20

    property int users: 0

    signal tick(real dt)

    function acquire() { root.users++ }
    function release() { root.users = Math.max(0, root.users - 1) }

    Timer {
        interval: Math.round(1000 / root.fps)
        repeat:   true
        running:  root.users > 0
        onTriggered: root.tick(interval / 1000)
    }
}
