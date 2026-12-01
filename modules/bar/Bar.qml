import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../theme.js" as Theme
import "../../services" as Svc
import "../../utils"
import "../notifications" as NotifUi
import "../timerdone" as TimerDoneUi

// Bar — the top panel: workspaces on the left, window title / playing track in
// the middle, tray, updates, connectivity, battery and clock on the right. Drawn
// as separate pills, or, in the merged styles (Svc.BarStyle), as blocks of one
// BarBackground shape. In focus mode it hides, and each side slides back down
// on its own while the pointer is pushed against the top edge above it.

PanelWindow {
    id: win

    signal requestSettingsOpen(int tabIndex)
    signal requestSpotlight(string mode)   // the timer tab: "timer" / "stopwatch"

    readonly property int barH: Svc.BarStyle.barH
    // The title tab's width: the Dashboard opens out of it (shell.qml)
    readonly property real titleW: titleCenter.width
    // The timer-done curtain waits while the Dashboard is out (shell.qml)
    property bool dashboardShown: false
    // modules/dictation (shell.qml): the mic pill's and the card's state
    property var dictation: null

    // Merged, the bar shows the notification popups; over a fullscreen window it
    // can't be seen, so they go back to the pills window (shell.qml)
    readonly property bool showsPopups: Svc.BarStyle.merged && visible && !hidden
                                        && !(Hyprland.focusedWorkspace?.hasFullscreen ?? false)

    anchors { top: true; left: true; right: true }
    // As tall as the screen, so the dropdowns are drawn in this same surface (one
    // blur pass with the bar, no popup windows). It stays this tall: resizing a
    // surface during an unfold stutters. The mask keeps it click-through except
    // for the bar strip and an open menu (not a closing one: its rows are going).
    implicitHeight: win.screen ? win.screen.height : 1080
    color: "transparent"
    mask: Region {
        x: 0; y: 0; width: win.width; height: win.hidden ? 0 : win.barH
        // In window coordinates: a Region follows only its own item's geometry
        Region { x: leftReveal.hotX;  y: 0; width: win.hidden ? leftReveal.hotW : 0;  height: leftReveal.height }
        Region { x: rightReveal.hotX; y: 0; width: win.hidden ? rightReveal.hotW : 0; height: rightReveal.height }
        Region { item: win.hidden && centreReveal.shown ? titleCenter : null }
        Region { item: menuLayer.activeMenu?.open ? menuLayer.activeMenu.gapArea : null }
        Region { item: menuLayer.activeMenu?.open ? menuLayer.activeMenu.bodyArea : null }
        Region { item: menuLayer.activeMenu?.open ? menuLayer.activeMenu.extraHitArea : null }
        Region { item: menuLayer.otherMenu?.gapArea ?? null }
        Region { item: menuLayer.otherMenu?.bodyArea ?? null }
        Region { item: menuLayer.otherMenu?.extraHitArea ?? null }
        Region { item: notifPanel }
        Region { item: timerDone.hitItem }
        // The mic held down: the whole surface, so a drag out of the bar keeps the pointer
        Region { x: 0; y: 0; width: dictationPill.holding ? win.width : 0; height: win.height }
    }

    WlrLayershell.layer:         WlrLayer.Top
    // Keys reach the bar only while a menu shows a text field (Wi-Fi password)
    // or the timer-done curtain is down (Esc, Enter)
    WlrLayershell.keyboardFocus: menuLayer.activeMenu?.wantsKeyboard || menuLayer.otherMenu?.wantsKeyboard
                                 || timerDone.wantsKeyboard
                                 ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // "frame": FrameZones reserves every edge, the bar spans the whole screen;
    // focus mode: the revealed sides float over the windows
    exclusionMode:               Svc.BarStyle.frame || win.hidden ? ExclusionMode.Ignore : ExclusionMode.Normal
    WlrLayershell.exclusiveZone: win.barH
    WlrLayershell.namespace:     "shell-bar"

    // ── MERGED BACKGROUND ─────────────────────────────────────────────────────
    BarBackground {
        id: barBackground
        anchors.fill: parent
        color:    Colors.bg
        leftEnd:  win.leftEnd
        rightEnd: win.rightEnd
        leftP:    leftReveal.p
        rightP:   rightReveal.p
        panelX:   notifPanel.x
        panelH:   notifPanel.panelH
        tabs:     titleCenter.tabs.map(t => ({ l: barContent.x + titleCenter.x + t.x,
                                               r: barContent.x + titleCenter.x + t.x + t.w,
                                               hf: t.hf * Math.max(0, centreReveal.p) }))
        tintTab:   titleCenter.tabs.findIndex(t => t.tint.a > 0)
        tintColor: tintTab >= 0 ? titleCenter.tabs[tintTab].tint : "transparent"
    }

    // The neck between the title tab's two halves while they split or join
    TabGoo {
        anchors.fill: parent
        active:     titleCenter.morphing && titleCenter.visible
        background: barBackground
        color:      Colors.bg
        rects:      titleCenter.tabs.map(t => {
            const x = barContent.x + titleCenter.x + t.x, hf = t.hf * Math.max(0, centreReveal.p)
            return Svc.BarStyle.merged
                ? { x: x, y: 0, w: t.w, h: win.barH * hf }
                : { x: x, y: barContent.y + titleCenter.y + win.slideY(centreReveal.p) + 17 - 17 * hf, w: t.w, h: 34 * hf }
        })
    }

    // Open dropdowns' bodies, as liquid hanging from the background (or from
    // their pills)
    BarGoo {
        anchors.fill: parent
        color:      Colors.bg
        menuHost:   menuLayer
        background: barBackground
        leftEnd:    win.leftEnd
        rightEnd:   win.rightEnd
        panelX:     notifPanel.x
        panelH:     notifPanel.panelH
        titleL:     barBackground.titleL
        titleR:     barBackground.titleR
        extra:      timerDone.bodies
    }

    // ── NOTIFICATIONS ─────────────────────────────────────────────────────────
    // Merged, popups hang from the right block (pills: NotificationPopup). The
    // panel is right-aligned to the screen side; if that would leave too little
    // block beside it for the inverted corner, it takes the block's full width.
    readonly property real rightEnd: barContent.x + rightRow.x - 8
    readonly property real leftEnd:  barContent.x + workspaces.width + 8
    readonly property real sideX:    width - (Svc.BarStyle.frame ? Svc.BarStyle.frameW : 0)

    NotifUi.NotificationPanel {
        id: notifPanel
        active:     win.showsPopups
        suppressed: menuLayer.activeMenu !== null
        x:     win.sideX - preferredW < win.rightEnd + 40 ? win.rightEnd : win.sideX - preferredW
        y:     win.barH
        width: win.sideX - x
    }

    // ── MENU LAYER ────────────────────────────────────────────────────────────
    // Dropdowns reparent here: under the pills (they draw the pill's background
    // as part of their shape), over the rest of the transparent surface. Merged,
    // they hang from the bar's bottom edge (`edgeY`) and BarGoo draws them
    Item {
        id: menuLayer
        anchors.fill: parent
        property Item activeMenu: null
        // A menu still open beside it (one its password field keeps open while
        // another opened) keeps its input and keyboard
        readonly property Item otherMenu: Array.from(children)
            .find(m => m !== activeMenu && m.open === true && m.hitArea !== undefined) ?? null
        readonly property bool merged: Svc.BarStyle.merged
        readonly property real edgeY:  win.barH
        readonly property real inset:  Svc.BarStyle.frame ? Svc.BarStyle.frameW : 0
        readonly property real blockL: win.rightEnd   // the right block's inner edge
        readonly property real blockR: win.leftEnd    // the left block's inner edge
    }

    // ── FOCUS-MODE REVEAL ─────────────────────────────────────────────────────
    // Focus mode (Svc.FocusMode) hides the bar but keeps this surface, floating
    // over the windows, with input only on a strip along the top edge above each
    // side (the Dashboard's trigger keeps the centre). Pushing the pointer there
    // reveals that side alone, out of the top edge: pills slide down, a merged
    // block grows down like the drawer and its content fades in once it is mostly
    // out. It goes 250 ms after the pointer has left it and its dropdowns are gone.
    // The title tab comes out on its own for a timer's last 10 s and a finished
    // timer, and stays while hovered.
    readonly property bool hidden: Svc.FocusMode.active

    // Shown dropdowns, each keeping its own side out (a tray submenu only shows
    // with its menu, which counts for it)
    readonly property var shownMenus: Array.from(menuLayer.children)
        .filter(m => m.isVisible === true && m.pill !== undefined)
    function menuOnLeft(m) { return m.pill.x + m.pill.width / 2 < win.width / 2 }

    function slideY(p)    { return Svc.BarStyle.merged ? 0 : -win.barH * (1 - p) }
    function partShown(p) { return Svc.BarStyle.merged ? p > 0.4 : p > 0.001 }

    // One side's hot strip (the whole side while it is out) and its reveal
    // progress `p`: 0 hidden, 1 out (OutBack overshoots it). Hidden, the strip
    // stays `cornerGap` away from the screen corners, so a click on a window's
    // close button or a browser tab pushed into the corner reaches the window
    readonly property real cornerGap: Theme.btnH
    component Reveal: Item {
        id: rv

        property bool hidden:         false   // focus mode
        property real barH:           0
        property bool contentHovered: false
        property bool menuShown:      false
        property real insetL:         0       // hidden: kept off the screen corner
        property real insetR:         0
        // The input area (Bar's mask), in window coordinates
        readonly property real hotX:  x + (shown ? 0 : insetL)
        readonly property real hotW:  width - (shown ? 0 : insetL + insetR)
        readonly property bool wanted: !hidden || zoneHover.hovered || contentHovered || menuShown

        property bool shown: true
        property real p:     1

        y:      0
        height: shown ? barH : 2

        HoverHandler { id: zoneHover }

        Timer {
            id: hideTimer
            interval: 250
            onTriggered: if (!rv.wanted) rv.shown = false
        }
        onWantedChanged: {
            if (wanted) { hideTimer.stop(); shown = true }
            else hideTimer.restart()
        }
        // Turning focus mode on hides at once (after `wanted` has caught up)
        onHiddenChanged: Qt.callLater(rv.settle)
        function settle() { if (!rv.wanted) { hideTimer.stop(); rv.shown = false } }
        Component.onCompleted: if (!wanted) { p = 0; shown = false }

        // Pills 300 ms in / 220 ms out, merged blocks 420 / 260 ms as in the
        // mockup; a reversal mid-way takes the remaining share
        NumberAnimation { id: anim; target: rv; property: "p" }
        onShownChanged: {
            anim.stop()
            const merged = Svc.BarStyle.merged, to = shown ? 1 : 0
            anim.to               = to
            anim.duration         = Math.max(1, (shown ? (merged ? 420 : 300) : (merged ? 260 : 220)) * Math.abs(to - p))
            anim.easing.type      = shown ? Easing.OutBack : Easing.InOutCubic
            anim.easing.overshoot = merged ? 1.3 : 1.70158
            anim.start()
        }
    }

    Reveal {
        id: leftReveal
        x:              0
        width:          win.leftEnd
        insetL:         win.cornerGap
        hidden:         win.hidden
        barH:           win.barH
        contentHovered: wsHover.hovered
        menuShown:      win.shownMenus.some(m => win.menuOnLeft(m))
    }

    Reveal {
        id: rightReveal
        x:              win.rightEnd
        width:          win.width - win.rightEnd
        insetR:         win.cornerGap
        hidden:         win.hidden
        barH:           win.barH
        contentHovered: rightHover.hovered
        menuShown:      win.shownMenus.some(m => !win.menuOnLeft(m))
    }

    Reveal {
        id: centreReveal
        x:              barContent.x + titleCenter.x
        width:          titleCenter.width
        hidden:         win.hidden
        barH:           win.barH
        contentHovered: centreHover.hovered
        menuShown:      titleCenter.urgent
    }

    Item {
        id: barContent
        anchors {
            top:         parent.top
            left:        parent.left
            right:       parent.right
            margins:     4
            leftMargin:  12
            rightMargin: 12
        }
        height: win.barH - 8

        Workspaces {
            id:         workspaces
            overlay:    menuLayer
            anchors.left:           parent.left
            anchors.verticalCenter: parent.verticalCenter
            opacity:    win.partShown(leftReveal.p) ? 1 : 0
            // Hidden, not just transparent: its looping animations stop with it
            visible:    opacity > 0
            transform:  Translate { y: win.slideY(leftReveal.p) }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
            HoverHandler { id: wsHover }
        }

        TitleCenter {
            id:         titleCenter
            anchors.centerIn: parent
            opacity:    win.partShown(centreReveal.p) ? 1 : 0
            visible:    opacity > 0
            transform:  Translate { y: win.slideY(centreReveal.p) }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
            HoverHandler { id: centreHover }
            onSpotlightRequested: (mode) => win.requestSpotlight(mode)
        }

        Row {
            id:      rightRow
            spacing: 10
            anchors.right:          parent.right
            anchors.verticalCenter: parent.verticalCenter
            opacity:   win.partShown(rightReveal.p) ? 1 : 0
            visible:   opacity > 0
            transform: Translate { y: win.slideY(rightReveal.p) }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
            HoverHandler { id: rightHover }

            RecordingPill {}

            DictationPill {
                id: dictationPill
                dictation: win.dictation
            }

            Updates {
                overlay: menuLayer
            }

            Tray {
                overlay: menuLayer
            }

            ConnectivityPill {
                overlay: menuLayer
                // Bubble signal up to shell.qml
                onRequestSettingsOpen: (tabIndex) => win.requestSettingsOpen(tabIndex)
            }

            Battery {}

            Clock {
                overlay: menuLayer
            }
        }
    }

    // ── DICTATION CARD ────────────────────────────────────────────────────────
    // Under the bar while dictating by click or shortcut; its right edge 60 px
    // past the mic's, as in the mockup
    DictationCard {
        dictation: win.dictation
        x: Math.min(barContent.x + rightRow.x + dictationPill.x + dictationPill.width + 60, win.width - 12) - width
        y: win.barH + 10
    }

    // ── TIMER DONE ────────────────────────────────────────────────────────────
    // A finished timer's curtain (and a sequence step's small popup), drawn in
    // this surface so it shares the bar's blur and fuses with it through BarGoo.
    // It waits under a fullscreen window, where this layer can't be seen
    TimerDoneUi.TimerDone {
        id: timerDone
        anchors.fill: parent
        blocked: win.dashboardShown
                 || ((Hyprland.focusedWorkspace?.hasFullscreen ?? false) && !Svc.Hypr.specialShown)
    }
}
