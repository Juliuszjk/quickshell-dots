pragma Singleton
import QtQuick
import Quickshell

// Motion — one shared 60 fps clock for continuous animations (the wavy seek bar,
// the Media tab's turning cover and drifting shapes, cava bars, SmoothedValue).
// Separate timers drift out of phase and each forces its own frame, so everything
// steps on this tick and a window redraws at most 60 times a second instead of
// the monitor's 240. 60 divides 240 evenly (4 refreshes per step); 20 fps looked
// choppy, and only the Dashboard and notification popups use it, briefly.
// Users call acquire() while they animate and release() after; the clock runs
// only while someone holds it. tick(dt) passes seconds since the last.

Singleton {
    id: root

    readonly property int fps: 60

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
