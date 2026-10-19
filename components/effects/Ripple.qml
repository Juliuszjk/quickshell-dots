import QtQuick

// Ripple — lightweight radial ripple overlay (simpler sibling of ClickRipple).
// Expands and fades simultaneously (ParallelAnimation vs ClickRipple's SequentialAnimation).
// Call burst(x, y) with local coordinates from a MouseArea.
//
// Usage:
//   Ripple { id: rpl; rippleColor: Qt.rgba(1, 1, 1, 0.10) }
//   MouseArea { onClicked: (m) => rpl.burst(m.x, m.y) }

Item {
    id: root
    anchors.fill: parent
    clip: true   // clip to parent bounds


    // ── PROPERTIES ────────────────────────────────────────────────────────────
    property color rippleColor: Qt.rgba(1, 1, 1, 0.10)

    // ── API ───────────────────────────────────────────────────────────────────
    function burst(px, py) {
        circle.x = px - circle.width  / 2
        circle.y = py - circle.height / 2
        anim.restart()
    }

    // ── RIPPLE CIRCLE ─────────────────────────────────────────────────────────
    Rectangle {
        id:     circle
        width:  Math.max(root.width, root.height) * 2.0
        height: width
        radius: width / 2
        color:  root.rippleColor
        opacity:0.0
        scale:  0.2
    }

    SequentialAnimation {
        id:      anim
        running: false

        // Snap to start state before animating
        ScriptAction { script: { circle.opacity = 0.9; circle.scale = 0.2 } }

        // Expand and fade simultaneously
        ParallelAnimation {
            NumberAnimation { target: circle; property: "scale";   to: 1.0; duration: 240;   easing.type: Easing.OutCubic }
            NumberAnimation { target: circle; property: "opacity"; to: 0.0;  duration: 260; easing.type: Easing.OutCubic }
        }
    }
}
