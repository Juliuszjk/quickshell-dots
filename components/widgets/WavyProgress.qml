import QtQuick

// WavyProgress — animated progress bar where the filled portion is a live sine wave.
// Layout: [~~wave~~·····gap·····———track———]
//   Left of value × width: animated wavy stroke (clipped)
//   Gap:                   small breathing room between wave tip and track
//   Right of gap:          flat track line
//
// Set active: true to start the wave animation; when false the wave collapses flat (amp=0).
// value is clamped to 0..1 internally via clamp01().

Item {
    id: root


    // ── STATE & PROPERTIES ────────────────────────────────────────────────────
    property real  value:      0.55   // progress 0..1
    property bool  active:     false  // start/stop wave animation

    property color color:      Qt.rgba(1, 1, 1, 0.65)
    property color trackColor: Qt.rgba(1, 1, 1, 0.18)

    property real  amplitude:  3
    property real  frequency:  0.15
    property real  lineWidth:  3
    property int   fps:        24
    property real  speed:      1.0
    property real  gap:        10

    implicitHeight: 12
    implicitWidth:  200
    clip: true

    property real phase: 0.0   // current wave phase (radians); wraps at 2π

    function clamp01(x) { return Math.max(0, Math.min(1, x)) }

    // ── ANIMATION TIMER ───────────────────────────────────────────────────────
    // Advances phase and requests a repaint each frame
    Timer {
        interval: Math.max(16, Math.floor(1000 / Math.max(1, root.fps)))
        repeat:   true
        running:  root.active
        onTriggered: {
            root.phase += 0.22 * root.speed
            if (root.phase > Math.PI * 2) root.phase -= Math.PI * 2   // wrap phase
            c.requestPaint()
        }
    }

    // Repaint on any visual property change
    onWidthChanged:      c.requestPaint()
    onHeightChanged:     c.requestPaint()
    onValueChanged:      c.requestPaint()
    onColorChanged:      c.requestPaint()
    onTrackColorChanged: c.requestPaint()

    // ── CANVAS ────────────────────────────────────────────────────────────────
    Canvas {
        id:             c
        anchors.fill:   parent
        antialiasing:   true
        renderTarget:   Canvas.FramebufferObject   // GPU-backed for smooth animation
        renderStrategy: Canvas.Threaded

        onPaint: {
            const ctx   = getContext("2d")
            ctx.clearRect(0, 0, width, height)

            const midY  = height / 2
            const amp   = root.active ? root.amplitude : 0
            const fillW = width * root.clamp01(root.value)

            // ── RIGHT TRACK (flat line after the gap) ─────────────────────────
            const trackStart = Math.min(width, fillW + root.gap)
            if (trackStart < width - 1) {
                ctx.lineWidth   = root.lineWidth
                ctx.lineCap     = "round"
                ctx.strokeStyle = root.trackColor
                ctx.beginPath()
                ctx.moveTo(trackStart, midY)
                ctx.lineTo(width, midY)
                ctx.stroke()
            }

            // ── LEFT WAVE (clipped to fill region) ────────────────────────────
            if (fillW > 2 && amp > 0.01) {
                ctx.save()
                ctx.beginPath()
                ctx.rect(0, 0, fillW, height)
                ctx.clip()   // clip wave to filled portion only

                ctx.lineWidth   = root.lineWidth
                ctx.lineCap     = "round"
                ctx.strokeStyle = root.color
                ctx.beginPath()

                // Dynamic step size — finer on narrow bars, coarser on wide ones
                const step = Math.max(2, Math.floor(width / 180))
                for (let x = 0; x <= width; x += step) {
                    const y = midY + Math.sin((x * root.frequency) + root.phase) * amp
                    if (x === 0) ctx.moveTo(x, y)
                    else         ctx.lineTo(x, y)
                }
                ctx.stroke()
                ctx.restore()
            }
        }
    }
}
