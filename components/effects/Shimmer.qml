import QtQuick

Item {
    id: root
    
    property bool enabled: true
    property int duration: 750
    
    anchors.fill: parent
    
    Rectangle {
        id: shimmerRect
        visible: root.enabled
        width: 52
        height: parent.height * 2
        color: "transparent"
        rotation: 20
        x: -100
        y: -parent.height / 2
        
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.18) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    NumberAnimation {
        id: shimmerAnim
        target: shimmerRect
        property: "x"
        from: -60
        to: root.width + 60
        duration: root.duration
        easing.type: Easing.InOutQuad
    }

    function trigger() {
        if (root.enabled) {
            shimmerAnim.restart()
        }
    }
}
