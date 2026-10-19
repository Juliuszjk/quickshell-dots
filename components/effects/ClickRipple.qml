import QtQuick

// ClickRipple — Material-style radial ripple overlay.
// Place inside any clickable Item and call burst(x, y) from its MouseArea:
//
//   ClickRipple { id: ripple }
//   MouseArea { onClicked: (m) => ripple.burst(m.x, m.y) }

Item {
    id: root
    anchors.fill: parent
    clip: true   // clip ripple circle to parent bounds

    property color color:    Qt.rgba(1, 1, 1, 0.12)   // ripple tint (white at low alpha)
    property int   duration: 450                        // full ripple animation duration (ms)


    // ── API ───────────────────────────────────────────────────────────────────
    // Trigger a ripple centred on (x, y) in local coordinates
    function burst(x, y) {
        rippleAnim.stop()
        ripple.x = x - ripple.width  / 2
        ripple.y = y - ripple.height / 2
        rippleAnim.start()
    }

    // ── RIPPLE CIRCLE ─────────────────────────────────────────────────────────
    Rectangle {
        id:     ripple
        width:  Math.max(root.width, root.height) * 2.2
        height: width
        radius: width / 2
        color:  root.color
        opacity:0
        scale:  0

        ParallelAnimation {
            id: rippleAnim

            // Expand from 0 to full size
            NumberAnimation {
                target:   ripple; property: "scale"
                from: 0.0; to: 1.0
                duration: root.duration; easing.type: Easing.OutQuart
            }

            // Fade in quickly, then fade out slowly
            SequentialAnimation {
                NumberAnimation {
                    target: ripple; property: "opacity"
                    from: 0.0; to: 0.4
                    duration: root.duration * 0.2
                    easing.type: Easing.OutQuad
                }
                NumberAnimation {
                    target: ripple; property: "opacity"
                    from: 0.4; to: 0.0
                    duration: root.duration * 0.8
                    easing.type: Easing.OutQuad
                }
            }
        }
    }
}
