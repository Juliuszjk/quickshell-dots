import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services" as Svc

// HubWindow — full-screen overlay that hosts the Hub panel.
// The panel itself is a fixed-width card anchored to the top-right corner.
// Clicking outside the panel or pressing Escape closes the Hub.
// P key toggles the power menu inside the Header.
//
// Heavy cards are lazy-loaded via Loader and staggered by one frame each
// to spread the initial render cost when the panel opens.

PanelWindow {
    id: win

    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }

    // ── LAYER SHELL ───────────────────────────────────────────────────────────
    margins { top: 2 }
    aboveWindows: true
    focusable:    visible
    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace:     "snes-hub"

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int panelW:        375
    readonly property int topGap:          8
    readonly property int rightGap:       10
    readonly property int loadStaggerMs:  16

    // ── CONFIG ────────────────────────────────────────────────────────────────
    readonly property string profileName:  Svc.Private.profileName

    signal settingsRequested()

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool batteryCardActive: false

    property bool loadMedia:    false
    property bool loadCalendar: false
    property bool loadNotifs:   false

    // ── HELPERS ───────────────────────────────────────────────────────────────
    function closeAll() {
        content.header.expanded = false
        win.batteryCardActive   = false
        win.visible             = false
    }

    function executeAction(action) {
        closeAll()
        Svc.PowerActions.run(action)
    }

    function _resetLazyLoad() {
        loadMedia    = false
        loadCalendar = false
        loadNotifs   = false
    }

    function _beginStaggeredLoad() {
        _resetLazyLoad()
        mediaLoadTimer.restart()
    }

    onVisibleChanged: {
        if (visible)
            _beginStaggeredLoad()
        else
            _resetLazyLoad()
    }

    // ── STAGGER TIMERS ────────────────────────────────────────────────────────
    Timer {
        id:       mediaLoadTimer
        interval: 0
        repeat:   false
        onTriggered: {
            win.loadMedia = true
            calendarLoadTimer.restart()
        }
    }
    Timer {
        id:       calendarLoadTimer
        interval: win.loadStaggerMs
        repeat:   false
        onTriggered: {
            win.loadCalendar = true
            notifLoadTimer.restart()
        }
    }
    Timer {
        id:       notifLoadTimer
        interval: win.loadStaggerMs
        repeat:   false
        onTriggered: win.loadNotifs = true
    }

    // ── ROOT ITEM ─────────────────────────────────────────────────────────────
    Item {
        id:           root
        anchors.fill: parent
        focus:        true

        Keys.onEscapePressed: closeAll()
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_P && content.header) {
                content.header.expanded = !content.header.expanded
                event.accepted          = true
            } else if (event.key === Qt.Key_Space && content.mediaCard?.hovered) {
                content.mediaCard.togglePlaying()
                event.accepted = true
            }
        }

        MouseArea {
            anchors.fill:    parent
            acceptedButtons: Qt.AllButtons
            preventStealing: true
            onPressed:       closeAll()
        }

        Content {
            id: content

            anchors.fill:       parent
            panelW:             win.panelW
            topGap:             win.topGap
            rightGap:           win.rightGap
            profileName:        win.profileName
            hubVisible:         win.visible
            batteryCardActive:  win.batteryCardActive
            loadMedia:          win.loadMedia
            loadCalendar:       win.loadCalendar
            loadNotifs:         win.loadNotifs

            onCloseRequested:         closeAll()
            onPowerAction: function(act) { executeAction(act) }
            onBatteryToggleRequested: win.batteryCardActive = !win.batteryCardActive
            onSettingsRequested:      win.settingsRequested()
        }
    }
}
