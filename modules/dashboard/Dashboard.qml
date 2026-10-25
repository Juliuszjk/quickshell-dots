import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../../services" as Svc
import "../../theme.js" as Theme
import "tabs" as Pages

// Dashboard — drawer that slides down from the top edge of the screen, after
// Caelestia's dashboard: tabs Dashboard, Media, Performance, Weather,
// Notifications and Tools. Pushing the pointer against the top edge above the bar's centre
// opens it; it closes when the pointer leaves or on Escape. Also reachable over
// IPC: `qs ipc call dashboard toggle` / `open <tab index 0–5>` / `close`.

Scope {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int triggerWidth:  420   // hover strip at the top edge (px)
    readonly property int triggerHeight: 2
    readonly property int closeDelayMs:  350   // grace time after the pointer leaves
    readonly property int pad:           14    // drawer inner padding

    readonly property var tabs: [
        { icon: "󰕮", label: "Dashboard"     },
        { icon: "󰝚", label: "Media"         },
        { icon: "󰓅", label: "Performance"   },
        { icon: "󰖐", label: "Weather"       },
        { icon: "󰂚", label: "Notifications" },
        { icon: "󱁤", label: "Tools"         }
    ]
    readonly property int tabDash:          0
    readonly property int tabMedia:         1
    readonly property int tabPerformance:   2
    readonly property int tabWeather:       3
    readonly property int tabNotifications: 4
    readonly property int tabTools:         5

    // Tools that pick from the screen run once the drawer is out of the way
    property var _afterClose: null
    function runAfterClose(fn) {
        root._afterClose = fn
        root.hide()
        afterCloseTimer.restart()
    }
    Timer {
        id: afterCloseTimer
        interval: 320
        onTriggered: { if (root._afterClose) root._afterClose(); root._afterClose = null }
    }

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool open:       false
    property int  currentTab: 0
    property bool _entered:   false   // closing on leave only after the pointer was inside

    signal settingsRequested()
    signal calendarRequested(string dateStr)

    // Always opens on the Dashboard tab unless a tab is asked for (IPC)
    function show(tab) {
        root.currentTab = tab !== undefined ? tab : 0
        root._entered = false
        root.open     = true
    }
    function hide()   { root.open = false }
    function toggle() { root.open ? root.hide() : root.show() }

    IpcHandler {
        target: "dashboard"
        function toggle(): void       { root.toggle() }
        function open(tab: int): void { root.show(tab) }
        function close(): void        { root.hide() }
    }

    // SystemStats feeds the uptime and the Performance tab while the drawer is open
    Binding {
        target:   Svc.SystemStats
        property: "running"
        value:    root.open
    }

    // The Spotify heart checks the current track only while the drawer is open
    Binding {
        target:   Svc.SpotifyLike
        property: "running"
        value:    root.open
    }

    // ── HOVER TRIGGER ─────────────────────────────────────────────────────────
    // A thin strip on the top edge; off while a window is fullscreen (games), so
    // nothing sits over it. While the drawer is open it only stops taking input:
    // hiding it would destroy and recreate the surface on every open and close
    PanelWindow {
        id: trigger

        anchors.top:    true
        implicitWidth:  root.triggerWidth
        implicitHeight: root.triggerHeight
        color:          "transparent"
        visible:        !(Hyprland.focusedWorkspace?.hasFullscreen ?? false)
        mask:           Region { item: root.open ? null : hoverArea }

        exclusionMode:           ExclusionMode.Ignore
        WlrLayershell.layer:     WlrLayer.Overlay
        WlrLayershell.namespace: "shell-dashboard-trigger"

        MouseArea {
            id: hoverArea
            anchors.fill: parent
            hoverEnabled: true
            enabled:      !root.open
            onEntered:    root.show()
        }
    }

    // ── DRAWER WINDOW ─────────────────────────────────────────────────────────
    PanelWindow {
        id: win

        // As wide as the drawer, as tall as the screen. A fixed height matters: a
        // surface that grows with the drawer is resized on every frame of an
        // unfolding menu (power, devices), which stutters; the height itself costs
        // nothing measurable
        anchors.top:    true
        implicitWidth:  Math.ceil(drawer.width)
        implicitHeight: win.screen ? win.screen.height : 1080
        color:          "transparent"
        visible:        root.open || drawer.offset < 1

        // Input only over the drawer itself; everything else stays click-through
        mask: Region { item: drawer }

        exclusionMode:               ExclusionMode.Ignore
        WlrLayershell.layer:         WlrLayer.Overlay
        WlrLayershell.namespace:     "shell-dashboard"
        // Exclusive while open: the drawer opens on hover, without a click that would
        // hand it focus on demand, and the calendar / power menu need the keyboard
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Timer {
            id: closeTimer
            interval: root.closeDelayMs
            onTriggered: if (!drawerHover.hovered) root.hide()
        }

        Item {
            id: drawer

            // 0 = shown, 1 = hidden above the screen edge
            property real offset: root.open ? 0 : 1
            Behavior on offset { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

            readonly property real flare: Theme.radiusOuter

            x:       Math.round((win.width - width) / 2)
            y:       -height * offset
            width:   body.implicitWidth + root.pad * 2 + flare * 2
            height:  body.implicitHeight + root.pad * 2
            opacity: 1 - offset * 0.6
            focus:   true

            Keys.onEscapePressed: root.hide()
            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Space && dashLoader.item?.mediaTile?.hovered) {
                    dashLoader.item.mediaTile.togglePlaying()
                    event.accepted = true
                }
            }

            HoverHandler {
                id: drawerHover
                onHoveredChanged: {
                    if (hovered) {
                        root._entered = true
                        closeTimer.stop()
                    } else if (root._entered) {
                        closeTimer.restart()
                    }
                }
            }

            DrawerBackground {
                anchors.fill: parent
                flare:        drawer.flare
            }

            // ── CONTENT ───────────────────────────────────────────────────────
            // Every tab gets the Dashboard tab's width; that tab stays loaded while
            // the drawer is open, so its size is always known
            ColumnLayout {
                id: body
                readonly property real tabWidth:  dashLoader.item ? dashLoader.item.implicitWidth  : 900
                readonly property real tabHeight: dashLoader.item ? dashLoader.item.implicitHeight : 500

                x:       drawer.flare + root.pad
                y:       root.pad - 4
                spacing: 12

                Tabs {
                    Layout.fillWidth: true
                    tabs:         root.tabs
                    currentIndex: root.currentTab
                    onSelected:   index => root.currentTab = index
                }

                Loader {
                    id: dashLoader
                    active:  root.open || drawer.offset < 1
                    visible: root.currentTab === root.tabDash
                    Layout.preferredWidth:  visible ? body.tabWidth : 0
                    Layout.preferredHeight: visible && item ? item.implicitHeight : 0
                    sourceComponent: Pages.DashTab {
                        active: root.open && root.currentTab === root.tabDash
                        onCloseRequested:       root.hide()
                        onSettingsRequested:    { root.hide(); root.settingsRequested() }
                        onPerformanceRequested: root.currentTab = root.tabPerformance
                        onCalendarRequested:    dateStr => { root.hide(); root.calendarRequested(dateStr) }
                        onPowerAction: act => {
                            root.hide()
                            Svc.PowerActions.run(act)
                        }
                    }
                }

                Loader {
                    active:  root.open && root.currentTab === root.tabMedia
                    visible: active
                    Layout.preferredWidth:  body.tabWidth
                    Layout.preferredHeight: item ? item.implicitHeight : 0
                    sourceComponent: Pages.MediaTab { active: root.open }
                }

                Loader {
                    active:  root.open && root.currentTab === root.tabPerformance
                    visible: active
                    Layout.preferredWidth:  body.tabWidth
                    Layout.preferredHeight: item ? item.implicitHeight : 0
                    sourceComponent: Pages.PerformanceTab { active: root.open }
                }

                Loader {
                    active:  root.open && root.currentTab === root.tabWeather
                    visible: active
                    Layout.preferredWidth:  body.tabWidth
                    Layout.preferredHeight: item ? item.implicitHeight : 0
                    sourceComponent: Pages.WeatherTab { active: root.open }
                }

                Loader {
                    active:  root.open && root.currentTab === root.tabNotifications
                    visible: active
                    Layout.preferredWidth:  body.tabWidth
                    Layout.preferredHeight: item ? item.implicitHeight : 0
                    sourceComponent: Pages.NotificationsTab {
                        active:    root.open
                        maxHeight: body.tabHeight   // the list scrolls past it
                    }
                }

                Loader {
                    active:  root.open && root.currentTab === root.tabTools
                    visible: active
                    Layout.preferredWidth:  body.tabWidth
                    Layout.preferredHeight: item ? item.implicitHeight : 0
                    sourceComponent: Pages.ToolsTab {
                        active:    root.open
                        maxHeight: body.tabHeight
                        onAfterClose: fn => root.runAfterClose(fn)
                    }
                }
            }
        }
    }
}
