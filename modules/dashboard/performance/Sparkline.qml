import QtQuick
import "../../../components" as Lib

// Sparkline — two filled line graphs over the same scale (network down / up),
// standing in for Caelestia's C++ SparklineItem. The scale eases towards the
// largest value shown, never below `minMax`.

Canvas {
    id: root

    property var   line1:      []
    property var   line2:      []
    property color line1Color: "white"
    property color line2Color: "white"
    property real  line1FillAlpha: 0.15
    property real  line2FillAlpha: 0.2
    property int   historyLength:  30
    property real  minMax:         1024

    readonly property real maxValue: scale.value
    Lib.SmoothedValue {
        id: scale
        target:  Math.max(root.minMax, ...root.line1, ...root.line2)
        epsilon: 1
    }

    onLine1Changed:    requestPaint()
    onLine2Changed:    requestPaint()
    onMaxValueChanged: requestPaint()
    onWidthChanged:    requestPaint()
    onHeightChanged:   requestPaint()

    function drawLine(ctx, data, colour, fillAlpha) {
        if (data.length < 2) return
        const step = width / (historyLength - 1)
        const x0   = width - (data.length - 1) * step
        const yOf  = v => height - 2 - (height - 4) * Math.min(1, v / root.maxValue)

        ctx.beginPath()
        ctx.moveTo(x0, yOf(data[0]))
        for (let i = 1; i < data.length; i++) {
            // Midpoint curves keep the line smooth without overshooting
            const xp = x0 + (i - 1) * step, xc = x0 + i * step
            ctx.bezierCurveTo((xp + xc) / 2, yOf(data[i - 1]), (xp + xc) / 2, yOf(data[i]), xc, yOf(data[i]))
        }
        ctx.strokeStyle = colour
        ctx.lineWidth   = 2
        ctx.stroke()

        ctx.lineTo(width, height)
        ctx.lineTo(x0, height)
        ctx.closePath()
        ctx.fillStyle = Qt.alpha(colour, fillAlpha)
        ctx.fill()
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        drawLine(ctx, root.line1, root.line1Color, root.line1FillAlpha)
        drawLine(ctx, root.line2, root.line2Color, root.line2FillAlpha)
    }
}
