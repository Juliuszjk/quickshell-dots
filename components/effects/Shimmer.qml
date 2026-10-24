import QtQuick

// Shimmer — diagonal light band that sweeps across its parent once per trigger().
// Put it inside a clipped (or masked) item and call trigger() on hover, or set
// `continuous` to keep it sweeping (a "working…" hint). The band is drawn only
// while it sweeps, so the parent can enable its mask just for `running`.

Item {
    id: root

    property bool  active:     true
    property int   duration:   750
    property real  bandWidth:  52
    property real  intensity:  0.18   // alpha at the band centre
    property color color:      "white"
    property bool  continuous: false
    readonly property bool running: anim.running

    onContinuousChanged: {
        if (continuous) { trigger(); return }
        anim.stop()
        band.x = -100
    }
    Component.onCompleted: if (continuous) trigger()

    anchors.fill: parent

    function trigger() {
        if (root.active) anim.restart()
    }

    Rectangle {
        id: band
        visible:  root.active && anim.running
        width:    root.bandWidth
        height:   parent.height * 2
        rotation: 20
        x: -100
        y: -parent.height / 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.alpha(root.color, root.intensity) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    NumberAnimation {
        id: anim
        target:   band
        property: "x"
        from:     -60
        to:       root.width + 60
        duration: root.duration
        loops:    root.continuous ? Animation.Infinite : 1
        easing.type: Easing.InOutQuad
    }
}
