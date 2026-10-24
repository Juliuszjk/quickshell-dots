import QtQuick
import "./components"

// Content — OSD layout: the pill (OsdPill) at the bottom centre, springing up
// and fading in with osdVisible the same way the toasts do.

Item {
    id: root

    required property bool osdVisible
    required property string activeType

    required property int volume
    required property bool muted
    required property bool isHeadphones
    required property int briPercent
    required property bool micMuted
    required property int nightMode

    required property var sizing
    required property var limits
    required property var icons
    required property color volSliderColor
    required property var volumeIconFn
    required property var brightnessIconFn

    signal toggleMute()
    signal setVolume(int value)
    signal setBrightness(int value)
    signal toggleMic()
    signal toggleNight()
    signal dragStarted()
    signal dragEnded()

    readonly property alias cards: pill

    anchors.fill: parent

    // 0 → 1 with osdVisible; overshoots a little on the way in
    property real a: osdVisible ? 1 : 0
    Behavior on a { SpringAnimation { spring: 4.8; damping: root.osdVisible ? 0.32 : 0.6; epsilon: 0.002 } }

    OsdPill {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom:           parent.bottom
        anchors.bottomMargin:     root.sizing.bottomMargin

        opacity:   Math.max(0, Math.min(1, root.a * 1.6))
        scale:     0.9 + 0.1 * root.a
        transform: Translate { y: (1 - root.a) * 22 }

        activeType:       root.activeType
        volume:           root.volume
        muted:            root.muted
        isHeadphones:     root.isHeadphones
        briPercent:       root.briPercent
        micMuted:         root.micMuted
        nightMode:        root.nightMode
        sliderColor:      root.volSliderColor
        sizing:           root.sizing
        limits:           root.limits
        icons:            root.icons
        volumeIconFn:     root.volumeIconFn
        brightnessIconFn: root.brightnessIconFn

        onToggleMute:    root.toggleMute()
        onSetVolume:     v => root.setVolume(v)
        onSetBrightness: v => root.setBrightness(v)
        onToggleMic:     root.toggleMic()
        onToggleNight:   root.toggleNight()
        onDragStarted:   root.dragStarted()
        onDragEnded:     root.dragEnded()
    }
}
