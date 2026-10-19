import QtQuick
import QtQuick.Layouts
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme

// BatteryHealthCard — expandable card shown in the Hub when the battery toggle is active.
// Shows battery health from the Battery service: capacity %, charge cycles, energy
// (full vs design) and time remaining. Collapses to zero height when inactive (animated).

Lib.Card {
    id: root
    Layout.fillWidth: true

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool active: false

    readonly property color textPrimary:   Theme.fgMain
    readonly property color textSecondary: Theme.fgMuted
    readonly property color accentAlt:     Theme.accentSlider

    // ── EXPAND / COLLAPSE ─────────────────────────────────────────────────────
    property real contentHeight: contentLayout.implicitHeight + (root.pad * 2)
    implicitHeight: active ? contentHeight : 0
    Behavior on implicitHeight { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    opacity: active ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

    visible: implicitHeight > 1
    clip:    true

    // Subtle hover tint shown while expanded
    Rectangle {
        parent:       root
        anchors.fill: parent
        z:            0
        radius:       root.radius
        color:        Theme.hoverSpotlight
        opacity:      root.active ? 0.18 : 0
    }

    // ── DERIVED VALUES ────────────────────────────────────────────────────────
    // Cycles and design capacity are sysfs reads, refreshed each time the card opens
    onActiveChanged: if (active) Svc.Battery.refreshHealth()

    readonly property real   healthPercent: Math.max(0, Math.min(100, Svc.Battery.healthPercent))
    readonly property string cyclesText:   Svc.Battery.cycles > 0 ? String(Svc.Battery.cycles) : "—"
    readonly property string energyText:   (Svc.Battery.energyFull > 0 && Svc.Battery.energyDesign > 0)
                                           ? (Svc.Battery.energyFull.toFixed(1) + " / " + Svc.Battery.energyDesign.toFixed(1) + " Wh") : "—"
    readonly property string timeText:     Svc.Battery.timeText
    readonly property string stateText:    Svc.Battery.stateText

    // ── CONTENT ───────────────────────────────────────────────────────────────
    ColumnLayout {
        id:               contentLayout
        spacing:          8
        Layout.fillWidth: true
        z:                1

        // Header row: title, icon, state label
        RowLayout {
            Layout.fillWidth: true
            spacing: 0
            Text { text: "Battery Health  "; color: Theme.fgMain;  font.family: Theme.textFont; font.pixelSize: 12; font.weight: Font.DemiBold }
            Text { text: "󱟢";               color: Theme.fgMain;  font.family: Theme.iconFont; font.pixelSize: 22;  Layout.fillWidth: true }
            Text { text: root.stateText;    color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 12 }
        }

        // Capacity bar section
        ColumnLayout {
            spacing:          4
            Layout.fillWidth: true

            RowLayout {
                Layout.fillWidth: true
                Text { text: Math.round(root.healthPercent) + "% capacity"; color: Theme.fgMain;  font.family: Theme.textFont; font.pixelSize: 14; Layout.fillWidth: true }
                Text { text: "Charge " + Svc.Battery.percent + "%";   color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 12 }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 7
                radius: 4
                color:  Theme.bgItem

                Rectangle {
                    height: parent.height
                    radius: parent.radius
                    width:  Math.max(4, parent.width * (root.healthPercent / 100))
                    color:  root.accentAlt
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                }
            }
        }

        // Stats row: cycles / energy / time remaining
        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            component StatCol: ColumnLayout {
                property string label:     ""
                property string value:     ""
                property int    valueSize: 15
                Layout.fillWidth: true
                spacing: 1
                Text { text: label; color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 9; opacity: 0.8; horizontalAlignment: Text.AlignHCenter; Layout.fillWidth: true }
                Text { text: value; color: Theme.fgMain;  font.family: Theme.textFont; font.pixelSize: valueSize; font.weight: Font.Medium; horizontalAlignment: Text.AlignHCenter; Layout.fillWidth: true }
            }

            StatCol { label: "Cycles";                 value: root.cyclesText; valueSize: 15;  Layout.preferredWidth: 1   }
            StatCol { label: "Energy (full / design)"; value: root.energyText; valueSize: 12; Layout.preferredWidth: 2   }
            StatCol { label: "Time remaining";         value: root.timeText;   valueSize: 12; Layout.preferredWidth: 1.5 }
        }
    }
}
