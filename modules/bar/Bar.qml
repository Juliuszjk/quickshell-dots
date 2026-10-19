import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services" as Svc
import "../../utils" as Utl
import "../../theme.js" as Theme

PanelWindow {
    id: win

    signal requestHubToggle()
    signal requestSettingsOpen(int tabIndex)

    anchors { top: true; left: true; right: true }
    implicitHeight: 40
    color: "transparent"

    WlrLayershell.layer:         WlrLayer.Top
    WlrLayershell.exclusiveZone: 38
    WlrLayershell.namespace:     "shell-bar"

    readonly property int batWarnLow:      Svc.Battery.batWarnLow
    readonly property int batWarnCritical: Svc.Battery.batWarnCritical
    readonly property var trayHidden:      ["spotify"]
    readonly property string clockDateFmt:  "ddd, MMM d"
    readonly property string clockTimeFmt:  "hh:mm"

    function det(cmd) { Utl.Helpers.det(cmd) }

    property int activeWsId: Svc.Hypr.activeWsId
    function getIcon(cls, title) { return Svc.Hypr.getIcon(cls, title) }

    QtObject {
        id: barPalette
        property color bg:             Utl.Colors.bg
        property color textPrimary:    Utl.Colors.textPrimary
        property color textSecondary:  Utl.Colors.textSecondary
        property color accent:         Utl.Colors.accent
        property color activePill:     Utl.Colors.activePill
        property color hoverSpotlight: Utl.Colors.hoverSpotlight
        property color hoverPillG0:    Utl.Colors.hoverPillG0
        property color hoverPillG1:    Utl.Colors.hoverPillG1
        property color hoverPillG2:    Utl.Colors.hoverPillG2
    }

    Item {
        anchors {
            fill:        parent
            margins:     4
            leftMargin:  12
            rightMargin: 12
        }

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
