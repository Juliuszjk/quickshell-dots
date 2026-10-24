import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services" as Svc
import "../../utils"
import "../../theme.js" as Theme

// Bar — the top panel: workspaces on the left, window title / playing track in
// the middle (or Apollo's island while the assistant is awake), tray, updates,
// connectivity, battery and clock on the right. Drawn as separate pills, or, in
// the merged styles (Svc.BarStyle), as blocks of one BarBackground shape.

PanelWindow {
    id: win

    signal requestSettingsOpen(int tabIndex)

    readonly property int barH: 40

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
    }

    WlrLayershell.layer:         WlrLayer.Top
    // "frame": FrameZones reserves every edge, the bar spans the whole screen
    exclusionMode:               Svc.BarStyle.frame ? ExclusionMode.Ignore : ExclusionMode.Normal
    WlrLayershell.exclusiveZone: Svc.BarStyle.merged ? win.barH : 38
    WlrLayershell.namespace:     "shell-bar"

    readonly property int batWarnLow:      Svc.Battery.batWarnLow
    readonly property int batWarnCritical: Svc.Battery.batWarnCritical
    readonly property var trayHidden:      ["spotify"]
    readonly property string clockDateFmt:  "ddd, MMM d"
    readonly property string clockTimeFmt:  "hh:mm"

    function det(cmd) { Helpers.det(cmd) }

    property int activeWsId: Svc.Hypr.activeWsId
    function getIcon(cls, title) { return Svc.Hypr.getIcon(cls, title) }

    QtObject {
        id: barPalette
        property color bg:             Colors.bg
        property color pillBg:         Svc.BarStyle.merged ? "transparent" : Colors.bg
        property color textPrimary:    Colors.textPrimary
        property color textSecondary:  Colors.textSecondary
        property color accent:         Colors.accent
        property color activePill:     Colors.activePill
        property color hoverSpotlight: Colors.hoverSpotlight
        property color hoverPillG0:    Colors.hoverPillG0
        property color hoverPillG1:    Colors.hoverPillG1
        property color hoverPillG2:    Colors.hoverPillG2
    }

    // ── MERGED BACKGROUND ─────────────────────────────────────────────────────
    BarBackground {
        anchors.fill: parent
        color:     barPalette.bg
        barH:      win.barH
        menuLayer: menuLayer
        leftEnd:   barContent.x + workspaces.width + 8
        rightEnd:  barContent.x + rightRow.x - 8
        // The title tab; while Apollo is awake it becomes Apollo's tab (and grows
        // with its card)
        titleL:    barContent.x + (apolloIsland.open ? apolloIsland.x + apolloIsland.capsule.x : titleCenter.x)
        titleR:    titleL + (apolloIsland.open ? apolloIsland.capsule.width : titleCenter.width)
        titleB:    apolloIsland.open ? barContent.y + apolloIsland.capsule.height + 4 : 0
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
        readonly property real inset:  Svc.BarStyle.frame ? 6 : 0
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
            win:        win
            barPalette: barPalette
            hyCache:    Svc.Hypr.hyCache
            anchors.left:           parent.left
            anchors.verticalCenter: parent.verticalCenter
        }

        TitleCenter {
            id:         titleCenter
            barPalette: barPalette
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

            Updates {
                barPalette: barPalette
                logic:      Svc.Updates
            }

            Tray {
                barPalette:  barPalette
                hiddenItems: win.trayHidden
                overlay:     menuLayer
            }

            ConnectivityPill {
                barPalette: barPalette
                overlay:    menuLayer
                // Bubble signal up to shell.qml
                onRequestSettingsOpen: (tabIndex) => win.requestSettingsOpen(tabIndex)
            }

            Battery {
                win:        win
                barPalette: barPalette
                logic:      Svc.Battery
            }

            Clock {
                win:        win
                barPalette: barPalette
                overlay:    menuLayer
            }
        }
    }
}
