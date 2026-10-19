import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../services" as Svc
import "../../theme.js" as Theme
import "."

// OsdWindow — shell entry point for volume / brightness / mic / night-light OSD.
// Backend logic lives here; UI is delegated to Content.qml.

PanelWindow {
    id: root

    OsdConfig { id: cfg }

    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.namespace:     "osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors.bottom: true
    exclusiveZone:  0
    implicitWidth:  cfg.sizing.windowW
    implicitHeight: cfg.sizing.windowH
    color:          "transparent"
    visible:        false

    property string activeType: "none"
    property bool   osdVisible: false
    property bool   isDragging: false

    // Values live in the shared services, so every view shows the same level
    readonly property int  briPercent: Svc.Brightness.percent
    readonly property int  volume:     Svc.Audio.volume
    readonly property bool muted:      Svc.Audio.muted
    readonly property bool micMuted:   Svc.Audio.micMuted

    property int  nightMode:    0
    property bool _readyNight:  false
    property bool isHeadphones: false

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
    FileView {
        id: nightWatcher
        path:         cfg.paths.night
        watchChanges: true
        preload:      true
        onFileChanged: reload()
        onLoaded:      root._readyNight = true
        onTextChanged: {
            const v = parseInt(text().trim(), 10)
            if (!isNaN(v)) {
                root.nightMode = v
            }
        }
    }

    Process { id: nightProc; running: false }

    function _toggleNight() {
        root.nightMode    = (root.nightMode + 1) % 3
        nightProc.command = cfg.cmds.nightToggle
        nightProc.running = true
        root._showOsd("brightness")
    }

    // ── VOLUME ────────────────────────────────────────────────────────────────
    Svc.CommandPoll {
        id: sinkPoll
        interval: cfg.timing.sinkPoll
        running:  true
        command:  cfg.cmds.sinkPoll
        parse: function(o) {
            const s = String(o).trim().toLowerCase()
            return s.indexOf("bluez") !== -1 || s.indexOf("headphone") !== -1 || s.indexOf("headset") !== -1
        }
        onUpdated: root.isHeadphones = Boolean(value)
    }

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
        onTriggered: { root.visible = false; root.activeType = "none" }
    }

    onOsdVisibleChanged: {
        if (osdVisible) {
            root.visible = true
            windowHideTimer.stop()
        } else {
            windowHideTimer.restart()
        }
    }

    OsdContent {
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
