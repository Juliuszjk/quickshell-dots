import QtQuick
import QtQuick.Layouts
import "../../../../services" as Svc
import "../../../../theme.js" as Theme

// DeviceBatteryList — one row per accessory from Svc.DeviceBattery: icon, name and
// a small bar per part (Galaxy Buds: L / R / Case). Unfolds under the Hub's
// Bluetooth button; the owner sets `expanded`.

Item {
    id: root

    property bool expanded: false

    readonly property bool shown: root.expanded && Svc.DeviceBattery.devices.length > 0

    implicitHeight: shown ? list.implicitHeight : 0
    clip:           true
    visible:        implicitHeight > 0

    Behavior on implicitHeight { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    // ── PART BAR ──────────────────────────────────────────────────────────────
    component PartBar: ColumnLayout {
        property string label:    ""
        property real   level:    0
        property bool   charging: false

        spacing: 3

        Rectangle {
            Layout.preferredWidth:  40
            Layout.preferredHeight: 6
            radius: 3
            color:  Theme.bgItem

            Rectangle {
                width:  parent.width * Math.max(0, Math.min(1, level))
                height: parent.height
                radius: parent.radius
                color:  level < 0.15 && !charging ? Theme.accentRed : Theme.accent
                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            }
        }

        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 2

            Text {
                text:           (label ? label + " " : "") + Math.round(level * 100)
                font.family:    Theme.textFont
                font.pixelSize: 10
                font.features:  { "tnum": 1 }
                color:          Theme.fgMuted
            }
            Text {
                visible:        charging
                text:           "󱐋" // charging bolt
                font.family:    Theme.iconFont
                font.pixelSize: 10
                color:          Theme.accent
            }
        }
    }

    // ── LIST ──────────────────────────────────────────────────────────────────
    Rectangle {
        id:     list
        width:  parent.width
        implicitHeight: rows.implicitHeight + Theme.padCard
        radius: Theme.radiusInner
        color:  Theme.subtleFill

        ColumnLayout {
            id:      rows
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.padCard / 2 }
            spacing: 2

            Repeater {
                model: Svc.DeviceBattery.devices

                RowLayout {
                    required property var modelData

                    Layout.fillWidth:       true
                    Layout.preferredHeight: 36
                    Layout.leftMargin:      8
                    Layout.rightMargin:     8
                    spacing:                10

                    Text {
                        text:           modelData.icon
                        font.family:    Theme.iconFont
                        font.pixelSize: 18
                        color:          Theme.accent
                    }
                    Text {
                        Layout.fillWidth: true
                        text:             modelData.name
                        elide:            Text.ElideRight
                        font.family:      Theme.textFont
                        font.pixelSize:   13
                        font.weight:      500
                        color:            Theme.fgMain
                    }
                    Repeater {
                        model: modelData.parts
                        PartBar {
                            required property var modelData
                            label:    modelData.label
                            level:    modelData.level
                            charging: modelData.charging
                        }
                    }
                }
            }
        }
    }
}
