import QtQuick
import "../../../theme.js" as Theme
import "."

OsdCard {
    id: root

    required property string activeType
    required property int volume
    required property bool muted
    required property bool isHeadphones
    required property int briPercent
    required property bool isDragging
    required property int volMax
    required property int briMin
    required property int briMax
    required property color sliderColor
    required property var icons
    required property var volumeIconFn
    required property var brightnessIconFn

    signal toggleMute()
    signal setVolume(int value)
    signal setBrightness(int value)
    signal dragStarted()
    signal dragEnded()
    signal volumeWheelDelta(int delta)
    signal brightnessWheelDelta(int delta)

    VolumePanel {
        anchors.fill: parent
        visible: root.activeType === "volume"

        volume:         root.volume
        muted:          root.muted
        isHeadphones:   root.isHeadphones
        isDragging:     root.isDragging
        volMax:         root.volMax
        sizing:         root.sizing
        opacities:      root.opacities
        timingAnim:     root.timingAnim
        sliderColor:    root.sliderColor
        icons:          root.icons
        volumeIconFn:   root.volumeIconFn

        onToggleMute:   root.toggleMute()
        onSetVolume:    v => root.setVolume(v)
        onDragStarted:  root.dragStarted()
        onDragEnded:    root.dragEnded()
        onWheelDelta:   d => root.volumeWheelDelta(d)
    }

    BrightnessPanel {
        anchors.fill: parent
        visible: root.activeType === "brightness"

        briPercent:       root.briPercent
        isDragging:       root.isDragging
        briMin:           root.briMin
        briMax:           root.briMax
        sizing:           root.sizing
        opacities:        root.opacities
        timingAnim:       root.timingAnim
        brightnessIconFn: root.brightnessIconFn

        onSetBrightness: v => root.setBrightness(v)
        onDragStarted:   root.dragStarted()
        onDragEnded:     root.dragEnded()
        onWheelDelta:    d => root.brightnessWheelDelta(d)
    }
}
