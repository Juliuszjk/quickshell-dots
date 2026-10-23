import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../performance" as Perf

// PerformanceTab — Caelestia's performance page on our services: CPU and GPU
// hero cards on top, storage / network / memory below, the battery tank and the
// game mode switch on the right. SystemStats polls the extra sources (sensors,
// GPU, disk, network) only while this tab is shown.

RowLayout {
    id: root

    property bool active: true

    spacing: Theme.gapCard

    Binding {
        target:   Svc.SystemStats
        property: "detailed"
        value:    root.active
    }
    // A destroyed Binding doesn't restore the old value, so stop the extra
    // polling explicitly when the tab is unloaded
    Component.onDestruction: Svc.SystemStats.detailed = false

    ColumnLayout {
        Layout.fillWidth:  true
        Layout.fillHeight: true
        spacing: Theme.gapCard

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.gapCard

            Perf.HeroCard {
                Layout.fillWidth:      true
                Layout.preferredWidth: 1
                icon:        "󰻠"
                label:       "CPU"
                subLabel:    Svc.SystemStats.cpuName
                usage:       Svc.SystemStats.cpu / 100
                temperature: Svc.SystemStats.cpuTemp
                accent:      Theme.accent
            }
            // A sleeping dGPU isn't queried (that would wake it), so it shows no values
            Perf.HeroCard {
                Layout.fillWidth:      true
                Layout.preferredWidth: 1
                icon:        "󰢮"
                label:       "GPU"
                subLabel:    Svc.SystemStats.gpuAsleep
                    ? "Asleep (not polled)"
                    : (Svc.SystemStats.gpuName || "Detecting GPU…")
                      + (Svc.SystemStats.gpuMemTotal > 0
                         ? " · " + (Svc.SystemStats.gpuMemUsed / 1024).toFixed(1) + " / " + Math.round(Svc.SystemStats.gpuMemTotal / 1024) + " GB"
                         : "")
                usage:       Svc.SystemStats.gpuAsleep ? NaN : Svc.SystemStats.gpu / 100
                temperature: Svc.SystemStats.gpuAsleep ? NaN : Svc.SystemStats.gpuTemp
                accent:      Theme.accentBlue
            }
        }

        RowLayout {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            spacing: Theme.gapCard

            Perf.StorageCard {
                Layout.fillHeight: true
            }
            Perf.NetworkCard {
                Layout.fillWidth:  true
                Layout.fillHeight: true
            }
            Perf.MemoryCard {
                Layout.fillHeight: true
            }
        }
    }

    ColumnLayout {
        Layout.fillHeight: true
        spacing: Theme.gapCard

        Perf.BatteryTank {
            Layout.fillHeight:     true
            Layout.preferredWidth: implicitWidth
        }
        Perf.GameModeTile {
            Layout.preferredWidth: implicitWidth
        }
    }
}
