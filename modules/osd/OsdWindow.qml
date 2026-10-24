import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services" as Svc
import "../../theme.js" as Theme
import "."
import "./components"

// OsdWindow — shell entry point for volume / brightness / mic / night-light OSD,
// and for the toasts (Svc.Toasts), which sit under the cards or above them while
// the OSD is up. Backend logic lives here; UI is delegated to Content.qml. Only
// the cards take input (mask); toasts are click-through.

PanelWindow {
    id: root

    OsdConfig { id: cfg }

    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.namespace:     "osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors.bottom: true
    exclusiveZone:  0
    implicitWidth:  cfg.sizing.windowW
    implicitHeight: cfg.sizing.windowH + cfg.sizing.toastRoom
    color:          "transparent"
    visible:        false

    mask: Region { item: root.osdVisible ? content.cards : null }

    property string activeType: "none"
    property bool   osdVisible: false
    property bool   isDragging: false

    // Values live in the shared services, so every view shows the same level
    readonly property int  briPercent: Svc.Brightness.percent
    readonly property int  volume:     Svc.Audio.volume
    readonly property bool muted:      Svc.Audio.muted
    readonly property bool micMuted:   Svc.Audio.micMuted

    readonly property int  nightMode:    Svc.NightLight.mode
    readonly property bool isHeadphones: Svc.Audio.headphones

    readonly property color volSliderColor: {
        const t  = Math.max(0, Math.min(1, (root.volume - 75) / 75.0))
        const c1 = Qt.color(Theme.accentSlider)
        const c2 = Qt.color(Theme.accentSlider2)
        return Qt.rgba(c1.r + (c2.r - c1.r) * t, c1.g + (c2.g - c1.g) * t, c1.b + (c2.b - c1.b) * t, 1.0)
    }

    readonly property color mainGlowColor: root._glowForActive(root.activeType)
    readonly property color sideGlowColor: root._glowForActive(root.activeType)

    function _glowForActive(type) {
        if (type === "volume") {
            const c = Qt.color(Theme.accentBlue)
            return Qt.rgba(c.r, c.g, c.b, root.muted ? 0.0 : (root.volume / 100) * cfg.opacities.volGlowMax)
        }
        if (type === "brightness") {
            const c = Qt.color(Theme.accentSlider)
            return Qt.rgba(c.r, c.g, c.b, (root.briPercent / 100) * cfg.opacities.briGlowMax)
        }
        return "transparent"
    }

    function _keepVisible() {
        root.osdVisible = true
        if (!root.isDragging) hideTimer.restart()
    }

    function _showOsd(type) {
        root.activeType = type
        root.osdVisible = true
        hideTimer.restart()
    }

    // ── MIC ───────────────────────────────────────────────────────────────────
    function _toggleMic() {
        Svc.Audio.toggleMute(Svc.Audio.source)
        root._showOsd("volume")
    }

    // ── NIGHT LIGHT ───────────────────────────────────────────────────────────
    function _toggleNight() {
        Svc.NightLight.cycle()
        root._showOsd("brightness")
    }

    // ── VOLUME ────────────────────────────────────────────────────────────────
    // Keybind script changed volume or mic mute → pop up
    Connections {
        target: Svc.Audio
        function onStepped() { root._showOsd("volume") }
    }

    function _setVolume(v) {
        Svc.Audio.setVolume(Svc.Audio.sink, v)
    }

    function _toggleMute() {
        Svc.Audio.toggleMute(Svc.Audio.sink)
        root.osdVisible = true
        hideTimer.restart()
    }

    // ── BRIGHTNESS ────────────────────────────────────────────────────────────
    Connections {
        target: Svc.Brightness
        function onStepped() { root._showOsd("brightness") }
    }

    function _setBrightness(p) {
        Svc.Brightness.set(p)
    }

    // ── VISIBILITY ────────────────────────────────────────────────────────────
    Timer {
        id: hideTimer
        interval: cfg.timing.osdHide
        onTriggered: { if (!root.isDragging) root.osdVisible = false }
    }

    Timer {
        id: windowHideTimer
        interval: cfg.timing.windowHide
        onTriggered: {
            if (root.anyVisible) return
            root.visible = false
            root.activeType = "none"
        }
    }

    // Mapped while the OSD or a toast is up, unmapped once both have animated out
    readonly property bool anyVisible: osdVisible || Svc.Toasts.current !== null || toast.shownNow
    onAnyVisibleChanged: {
        if (anyVisible) {
            root.visible = true
            windowHideTimer.stop()
        } else {
            windowHideTimer.restart()
        }
    }

    Toast {
        id: toast
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom:           parent.bottom
        anchors.bottomMargin:     toastLift
        property real toastLift: cfg.sizing.bottomMargin + (root.osdVisible ? cfg.sizing.mainCardH + 14 : 0)
        Behavior on toastLift { SpringAnimation { spring: 4.5; damping: 0.45; epsilon: 0.1 } }
    }

    OsdContent {
        id: content
        anchors.fill: parent

        osdVisible:       root.osdVisible
        activeType:       root.activeType
        isDragging:       root.isDragging
        volume:           root.volume
        muted:            root.muted
        isHeadphones:     root.isHeadphones
        briPercent:       root.briPercent
        micMuted:         root.micMuted
        nightMode:        root.nightMode
        sizing:           cfg.sizing
        opacities:        cfg.opacities
        timingAnim:       cfg.timingAnim
        limits:           cfg.limits
        icons:            cfg.icons
        volSliderColor:   root.volSliderColor
        mainGlowColor:    root.mainGlowColor
        sideGlowColor:    root.sideGlowColor
        volumeIconFn:     cfg.volumeIcon
        brightnessIconFn: cfg.brightnessIcon

        onToggleMute:   root._toggleMute()
        // Any user change keeps the OSD on screen (the hide timer waits for the drag to end)
        onSetVolume:     v => { root._setVolume(v);     root._keepVisible() }
        onSetBrightness: v => { root._setBrightness(v); root._keepVisible() }
        onToggleMic:    root._toggleMic()
        onToggleNight:  root._toggleNight()

        onDragStarted: {
            root.isDragging = true
            root.osdVisible = true
            hideTimer.stop()
        }

        onDragEnded: {
            root.isDragging = false
            hideTimer.restart()
        }
    }
}
