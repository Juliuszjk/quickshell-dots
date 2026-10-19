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

    property int  briPercent:  100
    property bool _readyBri: false
    property int  nightMode:  0
    property bool _readyNight: false

    property int  volume:      80
    property bool muted:       false
    property bool isHeadphones: false
    property bool _readyVol:   false

    property bool micMuted:    false
    property bool _readyMic:   false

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

    function _showOsd(type) {
        root.activeType = type
        root.osdVisible = true
        hideTimer.restart()
    }

    // ── MIC ───────────────────────────────────────────────────────────────────
    FileView {
        id: micWatcher
        path:         cfg.paths.mic
        watchChanges: true
        preload:      true
        onFileChanged: reload()
        onLoaded:      root._readyMic = true
        onTextChanged: {
            if (!root._readyMic || root.isDragging) return
            root.micMuted = (text().trim() === "true")
            root._showOsd("volume")
        }
    }

    Process { id: micProc; running: false }

    function _toggleMic() {
        micProc.command = cfg.cmds.micToggle
        micProc.running = true
        root.micMuted   = !root.micMuted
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

    FileView {
        id: volWatcher
        path:         cfg.paths.vol
        watchChanges: true
        preload:      true
        onFileChanged: reload()
        onLoaded:      root._readyVol = true
        onTextChanged: root._handleVol(text())
    }

    function _handleVol(raw) {
        if (!root._readyVol || root.isDragging) return
        const parts = raw.trim().split(":")
        if (parts.length < 2) return
        const v = parseInt(parts[0], 10)
        if (isNaN(v)) return
        root.volume = Math.max(0, Math.min(cfg.limits.volMax, v))
        root.muted  = (parts[1].trim() === "true")
        root._showOsd("volume")
    }

    Process { id: setVolProc; running: false }
    Process { id: muteProc; command: cfg.cmds.volMute; running: false }
    FileView { id: cacheWriter; path: cfg.paths.vol }

    Timer {
        id: setVolThrottle
        interval: cfg.timing.throttle
        property int pendingVol: -1
        onTriggered: {
            if (pendingVol < 0) return
            setVolProc.command = cfg.cmds.volSet(pendingVol)
            setVolProc.running = true
            cacheWriter.setText(pendingVol + ":" + (root.muted ? "true" : "false") + "\n")
            cacheWriter.save()
            pendingVol = -1
        }
    }

    function _setVolume(v) {
        v = Math.max(0, Math.min(cfg.limits.volMax, v))
        root.volume = v
        setVolThrottle.pendingVol = v
        if (!setVolThrottle.running) setVolThrottle.start()
    }

    function _toggleMute() {
        muteProc.running = true
        root.muted       = !root.muted
        root.osdVisible  = true
        hideTimer.restart()
    }

    // ── BRIGHTNESS ────────────────────────────────────────────────────────────
    FileView {
        id: briWatcher
        path:         cfg.paths.bri
        watchChanges: true
        preload:      true
        onFileChanged: reload()
        onLoaded:      root._readyBri = true
        onTextChanged: root._handleBri(text())
    }

    function _handleBri(raw) {
        if (root.isDragging) return
        const silent = raw.indexOf("silent") !== -1
        const v = parseInt(raw.trim(), 10)
        if (isNaN(v)) return
        root.briPercent = Math.max(0, Math.min(cfg.limits.briMax, v))
        if (root._readyBri && !silent) root._showOsd("brightness")
    }

    Process { id: setBriProc; running: false }

    Timer {
        id: setBriThrottle
        interval: cfg.timing.throttle
        property int pendingPercent: -1
        onTriggered: {
            if (pendingPercent < 0) return
            setBriProc.running = false
            setBriProc.command = cfg.cmds.briSet(pendingPercent)
            setBriProc.running = true
            pendingPercent = -1
        }
    }

    function _setBrightness(p) {
        p = Math.max(cfg.limits.briMin, Math.min(cfg.limits.briMax, p))
        root.briPercent = p
        setBriThrottle.pendingPercent = p
        if (!setBriThrottle.running) setBriThrottle.start()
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
        onSetVolume:    v => root._setVolume(v)
        onSetBrightness: v => root._setBrightness(v)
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

        onVolumeWheelDelta: d => {
            root._setVolume(root.volume + d)
            root.osdVisible = true
            hideTimer.restart()
        }

        onBrightnessWheelDelta: d => {
            root._setBrightness(root.briPercent + d)
            root.osdVisible = true
            hideTimer.restart()
        }
    }
}
