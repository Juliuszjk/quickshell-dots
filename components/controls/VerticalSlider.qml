import QtQuick
import QtQuick.Controls
import "../../theme.js" as Theme

// VerticalSlider — tall pill slider that fills from the bottom, with an icon at
// its foot (Dashboard brightness / volume). Same feel as ExpressiveSlider: the
// whole pill is the handle, a press squishes it, the wheel steps by `wheelStep`.
// Controlled: `value` is set by the owner, user input only emits moved(newValue).
// rightClicked() fires on a right-click anywhere; with iconClickable, a left click
// on the icon emits iconClicked() instead of moving the slider.

Item {
    id: root

    implicitWidth:  44
    implicitHeight: 150

    property string icon:        ""
    property real   from:        0
    property real   to:          100
    property real   value:       0
    property real   wheelStep:   5
    property color  accentColor: Theme.accent
    property bool   iconClickable: false
    readonly property bool pressed: slider.pressed

    signal moved(real v)
    signal rightClicked()
    signal iconClicked()

    Slider {
        id:           slider
        anchors.fill: parent
        orientation:  Qt.Vertical
        from:         root.from
        to:           root.to
        hoverEnabled: true
        padding:      0

        onMoved: root.moved(slider.value)

        // Follow the owner's value except mid-drag, so the pill doesn't jump back
        Binding on value { value: root.value; when: !slider.pressed; restoreMode: Binding.RestoreNone }

        background: Rectangle {
            width:  slider.width
            height: slider.height
            radius: width / 2
            color:  Theme.bgItem
            clip:   true

            transform: Scale {
                origin.x: slider.width  / 2
                origin.y: slider.height / 2
                xScale: slider.pressed ? 0.95 : 1.0
                yScale: slider.pressed ? 1.02 : 1.0
                Behavior on xScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                Behavior on yScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
            }

            // Fill from the bottom; never thinner than the pill is wide, so it stays round
            Rectangle {
                anchors.bottom: parent.bottom
                width:   parent.width
                height:  Math.max(parent.width, (1 - slider.visualPosition) * parent.height)
                radius:  parent.radius
                color:   root.accentColor
                opacity: 0.2 + ((1 - slider.visualPosition) * 0.6)
                Behavior on height  { NumberAnimation { duration: 80 } }
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom:           parent.bottom
                anchors.bottomMargin:     12
                text:           root.icon
                font.family:    Theme.iconFont
                font.pixelSize: 16
                color:          (1 - slider.visualPosition) > 0.12 ? Theme.fgOnAccent : Theme.fgMuted
                Behavior on color { ColorAnimation { duration: 200 } }
                scale: slider.hovered || slider.pressed ? 1.3 : 1.0
                Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
            }
        }

        handle: Item { width: 0; height: 0 }

        // A child of the Slider takes the right button before the control, which
        // would otherwise treat it as a press and jump to it
        MouseArea {
            anchors.fill:    parent
            acceptedButtons: Qt.RightButton
            onClicked:       root.rightClicked()
        }

        // Over the icon at the pill's foot; a child of the Slider, so it gets the
        // press before the control turns it into a jump
        MouseArea {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height:       parent.width
            enabled:      root.iconClickable
            cursorShape:  Qt.PointingHandCursor
            onClicked:    root.iconClicked()
        }

        // Inside the Slider, so it sees the wheel before the control swallows it
        WheelHandler {
            target: null
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (event) => {
                const step = event.angleDelta.y > 0 ? root.wheelStep : -root.wheelStep
                root.moved(Math.max(root.from, Math.min(root.to, root.value + step)))
            }
        }
    }
}
