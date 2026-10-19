import QtQuick

// WavyLine — animated sinusoidal line drawn on a Canvas.
// A sliding container (2× the visible width) creates seamless looping:
// the container slides from x=0 to x=-width, then wraps.
// Set running: true to start the animation.
//
// Expose lineWidth / amplitude as writable aliases so callers can
// override the defaults without touching the sizing object.

Item {
    id: root


    // ── PROPERTIES ────────────────────────────────────────────────────────────
    property color color:     "white"
    property real  lineWidth: 5   // writable override
    property real  amplitude: 6   // writable override
    property bool  running:   false

    // Repaint when visual parameters change
    onColorChanged:     canvas.requestPaint()
    onLineWidthChanged: canvas.requestPaint()
    onAmplitudeChanged: canvas.requestPaint()

    clip: true   // hide the overhanging second copy of the wave

    // ── SLIDING CONTAINER ─────────────────────────────────────────────────────
    // Double-wide so the second wave copy seamlessly fills the gap during the slide
    Item {
        id:     slider
        height: root.height
        width:  root.width * 2

        // Slides from 0 → -root.width, then wraps back instantly (loops: Infinite)
        NumberAnimation on x {
            from:     0
            to:       -root.width
            duration: 4000
            loops:    Animation.Infinite
            running:  root.running
        }

        Canvas {
            id:           canvas
            anchors.fill: parent
            renderTarget: Canvas.Image   // CPU rendering; fine for a thin line

            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)

                ctx.strokeStyle = root.color
                ctx.lineWidth   = root.lineWidth
                ctx.lineCap     = "round"
                ctx.beginPath()

                const midY       = height / 2
                // Double the cycles because the canvas is 2× wide
                const totalCycles = 2 * 2
                const freq        = (Math.PI * 2 * totalCycles) / width

                for (let x = 0; x <= width; x += 2) {
                    const y = midY + Math.sin(x * freq) * root.amplitude
                    if (x === 0) ctx.moveTo(x, y)
                    else         ctx.lineTo(x, y)
                }
                ctx.stroke()
            }

            onWidthChanged:  requestPaint()
            onHeightChanged: requestPaint()
        }
    }
}
