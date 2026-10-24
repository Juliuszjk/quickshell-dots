import QtQuick
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import "../effects"

// ButtonBase — rounded, hoverable press surface with an optional shimmer and a
// toggle (checked) state. Emits clicked(mouse); IconTextButton builds on it.

Item {
    id: root
    
    // Allow nesting content inside the button
    default property alias content: contentContainer.data
    
    // ── PUBLIC API ────────────────────────────────────────────────────────────
    property color bgColor: Qt.rgba(0.23, 0.25, 0.22, 0.25)
    property color hoverColor: Qt.rgba(1, 1, 1, 0.14)
    property color borderColor: "transparent"
    property color borderHoverColor: Qt.rgba(1, 1, 1, 0.20)
    property int borderWidth: 1
    property int radius: 17
    property bool shimmerEnabled: true
    
    property bool toggleable: false
    property bool checked: false
    property color checkedBgColor: root.bgColor
    
    signal clicked(var mouse)
    
    readonly property bool isHovered: hover.hovered
    readonly property bool isPressed: press.pressed
    readonly property color currentBgColor: (toggleable && checked) ? checkedBgColor : bgColor

    scale: (isHovered ? 1.06 : 1.0) * (isPressed ? 0.94 : 1.0)
    y: isPressed ? 2 : (isHovered ? -1 : 0)

    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.18 } }
    Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.radius
        visible: false
        antialiasing: true
    }

    // Masked only while the shimmer sweeps; the rectangles round themselves
    Item {
        anchors.fill: parent
        layer.enabled: shimmer.running
        layer.smooth: true
        layer.effect: OpacityMask { maskSource: mask }
        
        Rectangle {
            anchors.fill: parent
            radius: root.radius
            antialiasing: true
            color: root.currentBgColor
            Behavior on color { ColorAnimation { duration: 180 } }
            Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }
        
        Rectangle {
            anchors.fill: parent
            radius: root.radius
            antialiasing: true
            color: root.hoverColor
            opacity: root.isPressed ? 0.22 : (root.isHovered ? 0.14 : 0.0)
            Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
        
        Item {
            id: contentContainer
            anchors.fill: parent
        }

        Shimmer {
            id: shimmer
            active: root.shimmerEnabled
        }
    }
    
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        antialiasing: true
        border.width: root.borderWidth
        border.color: root.isHovered ? root.borderHoverColor : root.borderColor
        Behavior on border.color { ColorAnimation { duration: 160 } }
    }
    
    MouseArea {
        id: press
        anchors.fill: parent
        hoverEnabled: true
        onClicked: (mouse) => {
            if (root.toggleable) root.checked = !root.checked
            root.clicked(mouse)
        }
        onEntered: shimmer.trigger()
    }
    HoverHandler { id: hover }
}
