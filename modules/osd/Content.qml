import QtQuick
import QtQuick.Layouts
import "./components"

Item {
    id: root

    required property bool osdVisible
    required property string activeType
    required property bool isDragging

    required property int volume
    required property bool muted
    required property bool isHeadphones
    required property int briPercent
    required property bool micMuted
    required property int nightMode

    required property var sizing
    required property var opacities
    required property var timingAnim
    required property var limits
    required property var icons
    required property color volSliderColor
    required property color mainGlowColor
    required property color sideGlowColor
    required property var volumeIconFn
    required property var brightnessIconFn

    signal toggleMute()
    signal setVolume(int value)
    signal setBrightness(int value)
    signal toggleMic()
    signal toggleNight()
    signal dragStarted()
    signal dragEnded()
    signal volumeWheelDelta(int delta)
    signal brightnessWheelDelta(int delta)

    anchors.fill: parent

    AnimatedContainer {
        osdVisible: root.osdVisible
        timingAnim: root.timingAnim
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom:           parent.bottom
        anchors.bottomMargin:     root.sizing.bottomMargin

        Row {
            spacing: root.sizing.rowSpacing

            MainCard {
                width:  root.sizing.mainCardW
                height: root.sizing.mainCardH

                sizing:           root.sizing
                opacities:        root.opacities
                timingAnim:       root.timingAnim
                glowColor:        root.mainGlowColor
                activeType:       root.activeType
                volume:           root.volume
                muted:            root.muted
                isHeadphones:     root.isHeadphones
                briPercent:       root.briPercent
                isDragging:       root.isDragging
                volMax:           root.limits.volMax
                briMin:           root.limits.briMin
                briMax:           root.limits.briMax
                sliderColor:      root.volSliderColor
                icons:            root.icons
                volumeIconFn:     root.volumeIconFn
                brightnessIconFn: root.brightnessIconFn

                onToggleMute:           root.toggleMute()
                onSetVolume:            v => root.setVolume(v)
                onSetBrightness:        v => root.setBrightness(v)
                onDragStarted:          root.dragStarted()
                onDragEnded:            root.dragEnded()
                onVolumeWheelDelta:     d => root.volumeWheelDelta(d)
                onBrightnessWheelDelta: d => root.brightnessWheelDelta(d)
            }

            SideCard {
                width:  root.sizing.sideCardW
                height: root.sizing.sideCardH

                sizing:      root.sizing
                opacities:   root.opacities
                timingAnim:  root.timingAnim
                glowColor:   root.sideGlowColor
                activeType:  root.activeType
                micMuted:    root.micMuted
                nightMode:   root.nightMode
                sliderColor: root.volSliderColor
                icons:       root.icons

                onToggleMic:   root.toggleMic()
                onToggleNight: root.toggleNight()
            }
        }
    }
}
