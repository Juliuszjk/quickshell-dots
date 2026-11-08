import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../services" as Svc
import "../../utils"
import "../notifications" as NotifUi

// Bar — the top panel: workspaces on the left, window title / playing track in
// the middle, tray, updates, connectivity, battery and clock on the right. Drawn
// as separate pills, or, in the merged styles (Svc.BarStyle), as blocks of one
// BarBackground shape.

PanelWindow {
    id: win

    signal requestSettingsOpen(int tabIndex)

    readonly property int barH: Svc.BarStyle.barH
    // The title tab's width: the Dashboard opens out of it (shell.qml)
    readonly property real titleW: titleCenter.width

    // Merged, the bar shows the notification popups; over a fullscreen window it
    // can't be seen, so they go back to the pills window (shell.qml)
    readonly property bool showsPopups: Svc.BarStyle.merged && visible
                                        && !(Hyprland.focusedWorkspace?.hasFullscreen ?? false)

    anchors { top: true; left: true; right: true }
    // As tall as the screen, so the dropdowns are drawn in this same surface (one
    // blur pass with the bar, no popup windows). It stays this tall: resizing a
    // surface during an unfold stutters. The mask keeps it click-through except
    // for the bar strip and an open menu (not a closing one: its rows are going).
    implicitHeight: win.screen ? win.screen.height : 1080
    color: "transparent"
    mask: Region {
        x: 0; y: 0; width: win.width; height: win.barH
        Region { item: menuLayer.activeMenu?.open ? menuLayer.activeMenu.hitArea : null }
        Region { item: menuLayer.activeMenu?.open ? menuLayer.activeMenu.extraHitArea : null }
        Region { item: menuLayer.otherMenu?.hitArea ?? null }
        Region { item: menuLayer.otherMenu?.extraHitArea ?? null }
        Region { item: notifPanel }
    }

    WlrLayershell.layer:         WlrLayer.Top
    // Keys reach the bar only while a menu shows a text field (Wi-Fi password)
    WlrLayershell.keyboardFocus: menuLayer.activeMenu?.wantsKeyboard || menuLayer.otherMenu?.wantsKeyboard
                                 ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // "frame": FrameZones reserves every edge, the bar spans the whole screen
    exclusionMode:               Svc.BarStyle.frame ? ExclusionMode.Ignore : ExclusionMode.Normal
    WlrLayershell.exclusiveZone: win.barH
    WlrLayershell.namespace:     "shell-bar"

    // ── MERGED BACKGROUND ─────────────────────────────────────────────────────
    BarBackground {
        id: barBackground
        anchors.fill: parent
        color:    Colors.bg
        leftEnd:  win.leftEnd
        rightEnd: win.rightEnd
        panelX:   notifPanel.x
        panelH:   notifPanel.panelH
        titleL:   barContent.x + titleCenter.x
        titleR:   titleL + titleCenter.width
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
        }

        TitleCenter {
            id:         titleCenter
            anchors.centerIn: parent
        }

        Row {
            id:      rightRow
            spacing: 10
            anchors.right:          parent.right
            anchors.verticalCenter: parent.verticalCenter

            RecordingPill {}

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
}
