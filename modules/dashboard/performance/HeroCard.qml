import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../components" as Lib
import "../../../components/widgets"
import "../shared" as Shared

// HeroCard — big CPU / GPU card after Caelestia's: a usage ring with the icon,
// name and model, the temperature with a bar, and the usage percentage on a
// scalloped shape that gains lobes as the load grows. usage is 0..1, temperature
// in °C; NaN shows "…" (no reading yet, or the GPU is asleep).

Shared.Tile {
    id: root

    required property string icon
    required property string label
    required property string subLabel
    required property color  accent
    required property real   usage
    required property real   temperature

    implicitWidth:  360
    implicitHeight: 172

    CircularProgress {
        id: ring
        anchors { left: parent.left; top: parent.top; margins: Theme.padCard + 4 }
        implicitSize: 52
        thickness:    5
        gapAngle:     20
        value:        root.usage
        fgColour:     root.accent
        bgColour:     Qt.alpha(root.accent, 0.18)

        Text {
            anchors.centerIn: parent
            text:           root.icon
            font.family:    Theme.iconFont
            font.pixelSize: 20
            color:          root.accent
        }
    }

    ColumnLayout {
        anchors { left: ring.right; right: shape.left; verticalCenter: ring.verticalCenter; leftMargin: 14; rightMargin: 8 }
        spacing: 2

        Text {
            text:           root.label
            font.family:    Theme.textFont
            font.pixelSize: 17
            font.weight:    600
            color:          root.accent
        }
        Text {
            Layout.fillWidth: true
            text:           root.subLabel
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }
    }

    // ── TEMPERATURE ───────────────────────────────────────────────────────────
    ColumnLayout {
        anchors { left: parent.left; bottom: parent.bottom; margins: Theme.padCard + 6 }
        width:   140
        spacing: 6

        RowLayout {
            spacing: 6
            Text {
                text:           root.temperature > 90 ? "󰸁" : "󰔏"
                font.family:    Theme.iconFont
                font.pixelSize: 18
                color:          root.temperature > 90 ? Theme.accentRed : root.accent
            }
            Text {
                text:           isNaN(root.temperature) ? "…" : Math.round(root.temperature) + "°C"
                font.family:    Theme.textFont
                font.pixelSize: 15
                font.weight:    500
                color:          Theme.fgMain
            }
        }

        Rectangle {
            id: tempTrack
            Layout.fillWidth:       true
            Layout.preferredHeight: 6
            radius: 3
            color:  Qt.alpha(root.accent, 0.18)

            Rectangle {
                height: parent.height
                radius: parent.radius
                width:  tempBar.value
                color:  root.temperature > 90 ? Theme.accentRed : root.accent

                Lib.SmoothedValue {
                    id: tempBar
                    target:  isNaN(root.temperature) ? 0 : Math.max(tempTrack.height, tempTrack.width * Math.min(1, root.temperature / 100))
                    epsilon: 0.5
                }
            }
        }
    }

    // ── USAGE ─────────────────────────────────────────────────────────────────
    UsageShape {
        id: shape
        anchors { right: parent.right; bottom: parent.bottom; margins: Theme.padCard }
        implicitSize: 100
        usage:        isNaN(root.usage) ? 0 : root.usage
        color:        Qt.alpha(root.accent, 0.16)

        Text {
            anchors { bottom: parent.top; horizontalCenter: parent.horizontalCenter; bottomMargin: 2 }
            text:           "Usage"
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }
        Text {
            anchors.centerIn: parent
            text:           isNaN(root.usage) ? "…" : Math.round(root.usage * 100) + "%"
            font.family:    Theme.textFont
            font.pixelSize: 24
            font.weight:    700
            color:          root.accent
        }
    }
}
