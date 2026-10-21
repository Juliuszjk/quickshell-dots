import QtQuick

// VoiceWave — a filled ribbon that ripples like a voice: thick in the middle,
// pinched at both ends. `amplitude` (0..1) is the target size; the drawn size
// glides towards it, so coarse level updates (≈10 Hz) don't flicker.

Canvas {
    id: root

    // ── STATE & PROPERTIES ────────────────────────────────────────────────────
    property real  amplitude: 0.05   // target size 0..1
    property real  speed:     1.0    // phase drift multiplier
    property bool  running:   true
    property color color:     Qt.rgba(1, 1, 1, 0.65)
    property int   points:    40

    property real phase: 0
    property real amp:   0           // drawn size, eased towards `amplitude`

    implicitWidth:  64
    implicitHeight: 22
    antialiasing:   true
    renderTarget:   Canvas.FramebufferObject
    renderStrategy: Canvas.Threaded

    // ── ANIMATION TIMER ───────────────────────────────────────────────────────
    Timer {
        interval: 16
        repeat:   true
        running:  root.running && root.visible
        onTriggered: {
            root.phase += 0.016 * root.speed
            root.amp   += (root.amplitude - root.amp) * 0.06
            root.requestPaint()
        }
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        const mid = height / 2, n = points
        const edge = (i, sign) => {
            const f   = Math.sin(i / n * Math.PI)
            const off = (Math.sin(i * 0.32 + phase * 2.4 + (sign > 0 ? 0.8 : 0)) * 0.6
                       + Math.sin(i * 0.15 - phase * 1.5) * 0.4) * (mid - 2) * amp * f
            return mid + sign * (Math.abs(off) + 1)
        }
        ctx.beginPath()
        for (let i = 0; i <= n; i++) {
            const x = i / n * width
            if (i === 0) ctx.moveTo(x, edge(i, -1)); else ctx.lineTo(x, edge(i, -1))
        }
        for (let i = n; i >= 0; i--) ctx.lineTo(i / n * width, edge(i, 1))
        ctx.closePath()
        const g = ctx.createLinearGradient(0, 0, width, 0)
        g.addColorStop(0,   Qt.alpha(color, 0.25))
        g.addColorStop(0.5, color)
        g.addColorStop(1,   Qt.alpha(color, 0.25))
        ctx.fillStyle = g
        ctx.fill()
    }
}
