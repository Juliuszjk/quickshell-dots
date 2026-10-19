import QtQuick
import "../../../../theme.js" as Theme

// SunArc — dashed arc from sunrise to sunset with the sun (or the moon at night)
// at the current time, plus the two times underneath. Updates every minute.

Item {
    id: root

    property real sunrise: 0   // unix seconds; 0 = unknown (6:00 is assumed)
    property real sunset:  0   // unix seconds; 0 = unknown (18:00 is assumed)

    property real now: new Date().getTime() / 1000
    property real sr:  root.sunrise > 0 ? root.sunrise : new Date().setHours(6,0,0,0) / 1000
    property real ss:  root.sunset  > 0 ? root.sunset  : new Date().setHours(18,0,0,0) / 1000

    property bool isDay:    now >= sr && now <= ss
    property real progress: Math.max(0, Math.min(1, (now - sr) / (ss - sr)))

    // Parabola geometry (computed from tunables)
    property real startX: 50
    property real endX:   width - 35
    property real baseY:  height - 15
    property real cpX:    width / 2
    property real cpY:    4

    // Update sun position every minute
    Timer {
        interval:    60000
        running:     true
        repeat:      true
        onTriggered: parent.now = new Date().getTime() / 1000
    }

    // Dashed arc drawn via Canvas
    Canvas {
        anchors.fill: parent
        onWidthChanged:  requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.beginPath()
            ctx.strokeStyle = Theme.outline
            ctx.lineWidth   = 2
            ctx.setLineDash([4, 4])
            ctx.moveTo(parent.startX, parent.baseY)
            ctx.quadraticCurveTo(parent.cpX, parent.cpY, parent.endX, parent.baseY)
            ctx.stroke()
        }
    }

    // Sunrise time label
    Text {
        text: { const d = new Date(parent.sr * 1000); return d.getHours() + ":" + (d.getMinutes() < 10 ? "0" : "") + d.getMinutes() }
        font.family:    Theme.textFont
        font.pixelSize: 11
        color:          Theme.fgMuted
        x: parent.startX - implicitWidth / 2
        y: parent.baseY  + 8
    }

    // Sunset time label
    Text {
        text: { const d = new Date(parent.ss * 1000); return d.getHours() + ":" + (d.getMinutes() < 10 ? "0" : "") + d.getMinutes() }
        font.family:    Theme.textFont
        font.pixelSize: 11
        color:          Theme.fgMuted
        x: parent.endX  - implicitWidth / 2
        y: parent.baseY + 8
    }

    // Sun / moon icon moving along the parabola (Bezier interpolation)
    Text {
        property real t: parent.progress
        text:           parent.isDay ? "󰖙" : "󰖔"
        font.family:    Theme.iconFont
        font.pixelSize: 22
        color:          parent.isDay ? Theme.accent : Theme.fgMuted
        x: Math.pow(1-t,2)*parent.startX + 2*(1-t)*t*parent.cpX + Math.pow(t,2)*parent.endX - implicitWidth  / 2
        y: Math.pow(1-t,2)*parent.baseY  + 2*(1-t)*t*parent.cpY  + Math.pow(t,2)*parent.baseY - implicitHeight / 2
        Behavior on x { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
    }
}
