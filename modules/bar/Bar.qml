import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../services" as Svc
import "../../utils"
import "../notifications" as NotifUi

// Bar — the top panel: workspaces on the left, window title / playing track in
// the middle (or Apollo's island while the assistant is awake), tray, updates,
// connectivity, battery and clock on the right. Drawn as separate pills, or, in
// the merged styles (Svc.BarStyle), as blocks of one BarBackground shape.

PanelWindow {
    id: win

    signal requestSettingsOpen(int tabIndex)

    readonly property int barH: Svc.BarStyle.barH

    // Merged, the bar shows the notification popups; over a fullscreen window it
    // can't be seen, so they go back to the pills window (shell.qml)
    readonly property bool showsPopups: Svc.BarStyle.merged && visible
                                        && !(Hyprland.focusedWorkspace?.hasFullscreen ?? false)

    anchors { top: true; left: true; right: true }
    // As tall as the screen, so the dropdowns and Apollo's card are drawn in this
    // same surface (one blur pass with the bar, no popup windows). It stays this
    // tall: resizing a surface during an unfold stutters. The mask keeps it
    // click-through except for the bar strip, Apollo's capsule and an open menu.
    implicitHeight: win.screen ? win.screen.height : 1080
    color: "transparent"
    mask: Region {
        x: 0; y: 0; width: win.width; height: win.barH
        Region { item: apolloIsland.capsule }
        Region { item: menuLayer.activeMenu ? menuLayer.activeMenu.hitArea : null }
        Region { item: notifPanel }
    }

    WlrLayershell.layer:         WlrLayer.Top
    // "frame": FrameZones reserves every edge, the bar spans the whole screen
    exclusionMode:               Svc.BarStyle.frame ? ExclusionMode.Ignore : ExclusionMode.Normal
    WlrLayershell.exclusiveZone: win.barH
    WlrLayershell.namespace:     "shell-bar"

    // ── MERGED BACKGROUND ─────────────────────────────────────────────────────
    BarBackground {
        anchors.fill: parent
        color:     Colors.bg
        menuLayer: menuLayer
        leftEnd:   barContent.x + workspaces.width + 8
        rightEnd:  win.rightEnd
        panelX:    notifPanel.x
        panelH:    notifPanel.panelH
        // The title tab; while Apollo is awake it becomes Apollo's tab (and grows
        // with its card)
        titleL:    barContent.x + (apolloIsland.open ? apolloIsland.x + apolloIsland.capsule.x : titleCenter.x)
        titleR:    titleL + (apolloIsland.open ? apolloIsland.capsule.width : titleCenter.width)
        titleB:    apolloIsland.open ? barContent.y + apolloIsland.capsule.height + 4 : 0
    }

    // ── NOTIFICATIONS ─────────────────────────────────────────────────────────
    // Merged, popups hang from the right block (pills: NotificationPopup). The
    // panel is right-aligned to the screen side; if that would leave too little
    // block beside it for the inverted corner, it takes the block's full width.
    readonly property real rightEnd: barContent.x + rightRow.x - 8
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
    // they hang from the bar's bottom edge (`edgeY`) and BarBackground draws them
    Item {
        id: menuLayer
        anchors.fill: parent
        property Item activeMenu: null
        readonly property bool merged: Svc.BarStyle.merged
        readonly property real edgeY:  win.barH
        readonly property real inset:  Svc.BarStyle.frame ? Svc.BarStyle.frameW : 0
        readonly property real blockL: win.rightEnd   // the right block's inner edge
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
            anchors.left:           parent.left
            anchors.verticalCenter: parent.verticalCenter
        }

        TitleCenter {
            id:         titleCenter
            anchors.centerIn: parent
            opacity: apolloIsland.open ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
        }

        ApolloIsland {
            id: apolloIsland
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top:              parent.top
            height:                   parent.height
        }

        Row {
            id:      rightRow
            spacing: 10
            anchors.right:          parent.right
            anchors.verticalCenter: parent.verticalCenter

            RecordingPill {}

            Updates {}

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
