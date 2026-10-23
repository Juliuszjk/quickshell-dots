import QtQuick
import QtQuick.Layouts
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../cards" as Cards

// PerformanceTab — battery health, CPU / RAM usage and the game mode toggle.
// First version: Caelestia's performance cards (GPU, storage, network…) come next.

ColumnLayout {
    id: root

    property bool active: true

    spacing: Theme.gapCard
    implicitWidth: 520

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.gapCard

        Lib.ExpressiveButton {
            icon:   "󰻠"
            label:  "CPU " + Svc.SystemStats.cpu + "%"
            active: false
        }
        Lib.ExpressiveButton {
            icon:   "󰍛"
            label:  "RAM " + Svc.SystemStats.ram + "%"
            active: false
        }
        Lib.ExpressiveButton {
            icon:      "󰊴" // gamepad
            label:     "Game mode"
            active:    Svc.GameMode.active
            onClicked: Svc.GameMode.toggle()
        }
    }

    Cards.BatteryHealthCard {
        Layout.fillWidth: true
        active:           root.active
        interactive:      false
    }
}
