import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services" as Svc
import "."
import "./components"

// OsdWindow — shell entry point for the volume / brightness OSD pill and for the
// toasts (Svc.Toasts), which sit where the pill would be, or above it while the
// OSD is up. When to show it is decided here; the pill (OsdPill) reads the shared
// services itself. The pill and a shown toast take the pointer (mask), so nothing
// underneath reacts to it.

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

    mask: Region {
        Region { item: root.osdVisible ? pill : null }
        Region { item: toast.shownNow ? toast : null }
    }

    property string activeType: "none"
    property bool   osdVisible: false
    property bool   isDragging: false

    function _keepVisible() {
        root.osdVisible = true
        if (!root.isDragging) hideTimer.restart()
    }

    function _showOsd(type) {
        root.activeType = type
        root.osdVisible = true
        hideTimer.restart()
    }

    // ── VOLUME ────────────────────────────────────────────────────────────────
    // Keybind script changed volume or mic mute → pop up
    Connections {
        target: Svc.Audio
        function onStepped() { root._showOsd("volume") }
    }

    // ── BRIGHTNESS ────────────────────────────────────────────────────────────
    Connections {
        target: Svc.Brightness
        function onStepped() { root._showOsd("brightness") }
    }

    // ── VISIBILITY ────────────────────────────────────────────────────────────
    Timer {
        id: hideTimer
        interval: cfg.timing.osdHide
        onTriggered: { if (!root.isDragging && !pill.hovered) root.osdVisible = false }
    }

    // The pointer over the pill keeps it up; it goes the usual time after the pointer leaves
    Connections {
        target: pill
        function onHoveredChanged() { if (!pill.hovered && root.osdVisible) hideTimer.restart() }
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
        property real toastLift: cfg.sizing.bottomMargin + (root.osdVisible ? cfg.sizing.pillH + 14 : 0)
        Behavior on toastLift { SpringAnimation { spring: 4.5; damping: 0.45; epsilon: 0.1 } }
    }

    // 0 → 1 with osdVisible, the same way the toasts do; overshoots a little on the way in
    property real appear: osdVisible ? 1 : 0
    Behavior on appear { SpringAnimation { spring: 4.8; damping: root.osdVisible ? 0.32 : 0.6; epsilon: 0.002 } }

    OsdPill {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom:           parent.bottom
        anchors.bottomMargin:     cfg.sizing.bottomMargin

        opacity:   Math.max(0, Math.min(1, root.appear * 1.6))
        scale:     0.9 + 0.1 * root.appear
        transform: Translate { y: (1 - root.appear) * 22 }

        activeType: root.activeType
        cfg:        cfg

        // Any user change keeps the OSD on screen (the hide timer waits for the drag to end)
        onUsed: root._keepVisible()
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
