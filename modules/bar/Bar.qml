import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services" as Svc
import "../../utils"
import "../../theme.js" as Theme

// Bar — the top panel: workspaces on the left, window title / playing track in
// the middle (or Apollo's island while the assistant is awake), tray, updates,
// connectivity, battery and clock on the right.

PanelWindow {
    id: win

    signal requestHubToggle()
    signal requestSettingsOpen(int tabIndex)

    readonly property int barH: 40

    anchors { top: true; left: true; right: true }
    // Taller only while Apollo's card may drop below the bar; the mask keeps the
    // extra area click-through except for the capsule itself
    implicitHeight: apolloIsland.needsRoom ? barH + apolloIsland.reserveBelow : barH
    color: "transparent"
    mask: Region {
        x: 0; y: 0; width: win.width; height: win.barH
        Region { item: apolloIsland.capsule }
    }

    WlrLayershell.layer:         WlrLayer.Top
    WlrLayershell.exclusiveZone: 38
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
        property color textPrimary:    Colors.textPrimary
        property color textSecondary:  Colors.textSecondary
        property color accent:         Colors.accent
        property color activePill:     Colors.activePill
        property color hoverSpotlight: Colors.hoverSpotlight
        property color hoverPillG0:    Colors.hoverPillG0
        property color hoverPillG1:    Colors.hoverPillG1
        property color hoverPillG2:    Colors.hoverPillG2
    }

    Item {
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
            win:        win
            barPalette: barPalette
            hyCache:    Svc.Hypr.hyCache
            anchors.left:           parent.left
            anchors.verticalCenter: parent.verticalCenter
        }

        TitleCenter {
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
            spacing: 10
            anchors.right:          parent.right
            anchors.verticalCenter: parent.verticalCenter

            Updates {
                barPalette: barPalette
                logic:      Svc.Updates
            }

            Tray {
                hiddenItems: win.trayHidden
            }

            ConnectivityPill {
                barPalette: barPalette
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
            }
        }
    }
}
