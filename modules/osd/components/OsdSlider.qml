import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

Item {
    id: root

    required property int value
    required property int minimum
    required property int maximum
    required property bool isDragging
    required property var sizing
    required property var opacities
    required property var timingAnim
    required property color fillColor
    required property bool useGradient
    required property real dimmedOpacity

    signal sliderValueChanged(int value)
    signal dragStarted()
    signal dragEnded()
    signal wheelDelta(int delta)

    implicitWidth: track.width
    height: root.sizing.sliderContainerH
    opacity: root.dimmedOpacity
    Behavior on opacity { NumberAnimation { duration: root.timingAnim.colorMid } }

    Rectangle {
        id: track
        width:  parent.width
        height: root.isDragging ? root.sizing.sliderTrackDrag : root.sizing.sliderTrackNorm
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        color:  Qt.alpha(Theme.bgItem, root.opacities.sliderTrack)
        Behavior on height { NumberAnimation { duration: root.timingAnim.trackH; easing.type: Easing.OutQuad } }
    }

    Rectangle {
        id: fill
        height: track.height
        width:  Math.max(track.radius * 2, track.width * ((root.value - root.minimum) / Math.max(1, root.maximum - root.minimum)))
        radius: track.radius
        anchors.verticalCenter: track.verticalCenter

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: root.useGradient ? Qt.darker(root.fillColor, 1.15) : root.fillColor }
            GradientStop { position: 1.0; color: root.useGradient ? Qt.lighter(root.fillColor, 1.25) : root.fillColor }
        }

        Behavior on width { NumberAnimation { duration: root.isDragging ? 0 : root.timingAnim.trackW; easing.type: Easing.OutQuad } }

        Rectangle {
            width:  root.isDragging ? root.sizing.sliderThumbDrag : root.sizing.sliderThumbNorm
            height: width
            radius: width / 2
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            color:  Qt.lighter(root.fillColor, 1.4)
            Behavior on width { NumberAnimation { duration: root.timingAnim.thumbSize; easing.type: Easing.OutQuad } }

            Rectangle {
                width:  root.sizing.sliderThumbDot
                height: root.sizing.sliderThumbDot
                radius: root.sizing.sliderThumbDotR
                anchors.centerIn: parent
                color:  "white"
                opacity: root.opacities.thumbDot
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor

        function valueFromX(mx) {
            return Math.round(Math.max(root.minimum, Math.min(root.maximum, root.minimum + (mx / track.width) * (root.maximum - root.minimum))))
        }

        onPressed:         mouse => { root.dragStarted(); root.sliderValueChanged(valueFromX(mouse.x)) }
        onPositionChanged: mouse => { if (!pressed) return; root.sliderValueChanged(valueFromX(mouse.x)) }
        onReleased:        root.dragEnded()
        onWheel:           wheel => root.wheelDelta(wheel.angleDelta.y > 0 ? 5 : -5)
    }
}
