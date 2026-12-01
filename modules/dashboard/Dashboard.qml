import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../../services" as Svc
import "../../theme.js" as Theme
import "tabs" as Pages

// Dashboard — drawer that flows out of the top edge of the screen, after
// Caelestia's dashboard: the bar's title tab stretches down, then widens into
// the drawer (from the top edge where there is no tab). Tabs Dashboard, Media, Performance, Weather,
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

    // The bar's title tab, where the drawer starts (bound in shell.qml); without
    // it (pills style, bar hidden) the drawer starts at the top edge
    property real tabW:     0
    property bool tabShown: false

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
        interval: 660   // the drawer's close (640 ms)
        onTriggered: { if (root._afterClose) root._afterClose(); root._afterClose = null }
    }

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool open:       false
    // Open or still folding away (the timer-done curtain waits for it)
    readonly property bool shown: open || drawer.shown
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
    // nothing sits over it, unless a special workspace is shown above it. While
    // the drawer is open it only stops taking input: hiding it would destroy and
    // recreate the surface on every open and close
    PanelWindow {
        id: trigger

        anchors.top:    true
        implicitWidth:  root.triggerWidth
        implicitHeight: root.triggerHeight
        color:          "transparent"
        visible:        !(Hyprland.focusedWorkspace?.hasFullscreen ?? false) || Svc.Hypr.specialShown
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
        // + room for the width's OutBack overshoot (< 10 % of the drawer, half per side)
        implicitWidth:  Math.ceil(drawer.width * 1.1) + 2
        implicitHeight: win.screen ? win.screen.height : 1080
        color:          "transparent"
        visible:        root.open || drawer.shown

        // Input only over the drawer's current shape; everything else stays click-through
        mask: Region { item: reveal }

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

            readonly property real flare: Theme.radiusOuter

            x:       Math.round((win.width - width) / 2)
            width:   body.implicitWidth + root.pad * 2 + flare * 2
            height:  body.implicitHeight + root.pad * 2
            focus:   true

            // ── UNFOLD ────────────────────────────────────────────────────────
            // As in the approved mockup (D2): the title tab stretches down first
            // (hP, OutBack) and widens 90 ms later (wP, a stronger OutBack); the
            // bottom edge sags with the downward speed. Closing narrows first and
            // pulls up 120 ms later (InOutCubic). Open 560 / close 640 ms, as the
            // bar menus. Only the shape changes; the surface keeps its size.
            property real hP: 0
            property real wP: 0
            readonly property bool shown: hP > 0.001 || wP > 0.001

            readonly property real startW: root.tabShown && root.tabW > 0 ? root.tabW : root.triggerWidth
            readonly property real startH: root.tabShown ? Svc.BarStyle.barH : 0
            readonly property real fullW:  width - 2 * flare
            readonly property real shapeW: Math.max(0, startW + (fullW - startW) * wP)
            readonly property real shapeH: Math.max(0, startH + (height - startH) * hP)

            function unfold(open) {
                hAnim.stop(); wAnim.stop()
                const to = open ? 1 : 0, dh = Math.abs(to - hP), dw = Math.abs(to - wP)
                hPause.duration = open ? 0 : 120 * dh
                hNum.to = to
                hNum.duration = Math.max(1, (open ? 560 : 520) * dh)
                hNum.easing.type = open ? Easing.OutBack : Easing.InOutCubic
                wPause.duration = open ? 90 * dw : 0
                wNum.to = to
                wNum.duration = Math.max(1, (open ? 560 : 520) * dw)
                wNum.easing.type = open ? Easing.OutBack : Easing.InOutCubic
                bulge = 0
                lastH = shapeH
                hAnim.start(); wAnim.start()
            }
            Connections {
                target: root
                function onOpenChanged() { drawer.unfold(root.open) }
            }

            SequentialAnimation {
                id: hAnim
                PauseAnimation  { id: hPause }
                NumberAnimation { id: hNum; target: drawer; property: "hP"; easing.overshoot: 1.3 }
            }
            SequentialAnimation {
                id: wAnim
                PauseAnimation  { id: wPause }
                NumberAnimation { id: wNum; target: drawer; property: "wP"; easing.overshoot: 1.6 }
            }

            // Sag from the downward speed (px/ms × 26, at most 46 px), as in the
            // mockup; only while unfolding, so it costs nothing at rest
            property real bulge: 0
            property real lastH: 0
            FrameAnimation {
                running: hAnim.running && root.open
                onTriggered: {
                    const v = frameTime > 0 ? (drawer.shapeH - drawer.lastH) / (frameTime * 1000) : 0
                    drawer.lastH = drawer.shapeH
                    drawer.bulge = 0.6 * Math.max(0, Math.min(46, v * 26)) + 0.4 * drawer.bulge
                }
                onRunningChanged: if (!running) drawer.bulge = 0
            }

            // The Media tab's search field takes the keys while it is shown; any
            // other tab hands them back to the drawer (Escape, Space)
            Connections {
                target: root
                function onCurrentTabChanged() { if (root.currentTab !== root.tabMedia) drawer.forceActiveFocus() }
            }

            // The Dashboard tab's app mixer and calendar class panel close first
            Keys.onEscapePressed: {
                if (root.currentTab === root.tabDash && dashLoader.item?.mixerOpen) dashLoader.item.closeMixer()
                else if (root.currentTab === root.tabDash && dashLoader.item?.calendarPanelOpen) dashLoader.item.closeCalendarPanel()
                else root.hide()
            }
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
                x:      (drawer.width - width) / 2
                width:  drawer.shapeW + 2 * drawer.flare
                height: drawer.shapeH
                flare:  drawer.flare
                radius: Theme.radiusInner + (Theme.radiusOuter - Theme.radiusInner) * Math.min(1, drawer.hP)
                bulge:  drawer.bulge
                visible: drawer.shown
            }

            // ── CONTENT ───────────────────────────────────────────────────────
            // Clipped to the current shape and shown once it has spread most of
            // the way; also the input region (win.mask)
            Item {
                id: reveal
                x:      (drawer.width - width) / 2
                width:  drawer.shapeW
                height: drawer.shapeH
                clip:   true

                Item {
                    x:       -reveal.x
                    width:   drawer.width
                    height:  drawer.height
                    opacity: root.open && drawer.wP > 0.8 ? 1 : 0
                    enabled: root.open   // no clicks on the faded content while it pulls up
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }

                    // Every tab gets the Dashboard tab's width; that tab stays loaded while
                    // the drawer is open, so its size is always known
                    // Tabs stay loaded until the closing shape is gone: unloading one at
                    // once would collapse drawer.height to the tab bar mid-animation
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
                            active:  root.open || drawer.shown
                            visible: root.currentTab === root.tabDash
                            Layout.preferredWidth:  visible ? body.tabWidth : 0
                            Layout.preferredHeight: visible && item ? item.implicitHeight : 0
                            sourceComponent: Pages.DashTab {
                                active: root.open && root.currentTab === root.tabDash
                                onCloseRequested:       root.hide()
                                onSettingsRequested:    { root.hide(); root.settingsRequested() }
                                onPerformanceRequested: root.currentTab = root.tabPerformance
                                onMediaRequested:       root.currentTab = root.tabMedia
                                onCalendarRequested:    dateStr => { root.hide(); root.calendarRequested(dateStr) }
                                onPowerAction: act => {
                                    root.hide()
                                    Svc.PowerActions.run(act)
                                }
                            }
                        }

                        Loader {
                            active:  (root.open || drawer.shown) && root.currentTab === root.tabMedia
                            visible: active
                            Layout.preferredWidth:  body.tabWidth
                            Layout.preferredHeight: item ? item.implicitHeight : 0
                            sourceComponent: Pages.MediaTab {
                                active:    root.open
                                maxHeight: body.tabHeight
                            }
                        }

                        Loader {
                            active:  (root.open || drawer.shown) && root.currentTab === root.tabPerformance
                            visible: active
                            Layout.preferredWidth:  body.tabWidth
                            Layout.preferredHeight: item ? item.implicitHeight : 0
                            sourceComponent: Pages.PerformanceTab { active: root.open }
                        }

                        Loader {
                            active:  (root.open || drawer.shown) && root.currentTab === root.tabWeather
                            visible: active
                            Layout.preferredWidth:  body.tabWidth
                            Layout.preferredHeight: item ? item.implicitHeight : 0
                            sourceComponent: Pages.WeatherTab { active: root.open }
                        }

                        Loader {
                            active:  (root.open || drawer.shown) && root.currentTab === root.tabNotifications
                            visible: active
                            Layout.preferredWidth:  body.tabWidth
                            Layout.preferredHeight: item ? item.implicitHeight : 0
                            sourceComponent: Pages.NotificationsTab {
                                active:    root.open
                                maxHeight: body.tabHeight   // the list scrolls past it
                            }
                        }

                        Loader {
                            active:  (root.open || drawer.shown) && root.currentTab === root.tabTools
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
    }
}
