import QtQuick

// Shimmer — diagonal light band that sweeps across its parent once per trigger().
// Put it inside a clipped (or masked) item and call trigger() on hover.

Item {
    id: root

    property bool  active:    true
    property int   duration:  750
    property real  bandWidth: 52
    property real  intensity: 0.18   // white alpha at the band centre

    anchors.fill: parent

    function trigger() {
        if (root.active) anim.restart()
    }

    Rectangle {
        id: band
        visible:  root.active
        width:    root.bandWidth
        height:   parent.height * 2
        rotation: 20
        x: -100
        y: -parent.height / 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, root.intensity) }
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
        easing.type: Easing.InOutQuad
    }
}
