import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme

// BatteryTank — the laptop battery as a tank that fills from the bottom, after
// Caelestia's: state and time left, health and cycles, the charge in large type.
// The content is drawn twice, the second copy in on-accent colours and clipped
// to the fill, so text stays readable where the level crosses it.

Rectangle {
    id: root

    property real level: Svc.Battery.percent / 100
    Behavior on level { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }

    // Cycles and design capacity are sysfs reads, refreshed when the tab opens
    Component.onCompleted: Svc.Battery.refreshHealth()

    implicitWidth:  150
    implicitHeight: 200
    radius: Theme.radiusOuter
    color:  Theme.bgItem
    clip:   true

    readonly property string stateLine: {
        if (Svc.Battery.full) return "Full"
        if (Svc.Battery.charging) return Svc.Battery.timeText === "Full" ? "Plugged in" : "Charging"
        return Svc.Battery.timeText.replace(/^↓ /, "") + " left"
    }
    readonly property string healthLine: Svc.Battery.healthPercent > 0 ? "Health " + Math.round(Svc.Battery.healthPercent) + "%" : ""
    readonly property string cyclesLine: Svc.Battery.cycles > 0 ? Svc.Battery.cycles + " cycles" : ""

    component Contents: ColumnLayout {
        property color accentColour
        property color textColour
        property color subTextColour

        spacing: 0

        Text {
            text:           "󰁹"
            font.family:    Theme.iconFont
            font.pixelSize: 26
            color:          parent.accentColour
        }
        Text {
            text:           "Battery"
            font.family:    Theme.textFont
            font.pixelSize: 14
            font.weight:    600
            color:          parent.textColour
        }
        Text {
            Layout.fillWidth: true
            text:           root.healthLine
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          parent.subTextColour
        }
        Text {
            Layout.fillWidth: true
            visible:        text !== ""
            text:           root.cyclesLine
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          parent.subTextColour
        }

        Item { Layout.fillHeight: true }

        Text {
            Layout.alignment: Qt.AlignRight
            text:           root.stateLine
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          parent.subTextColour
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: 2

            Text {
                text:           "󱐋"
                font.family:    Theme.iconFont
                font.pixelSize: 22
                color:          parent.parent.accentColour
                scale:          Svc.Battery.charging ? 1 : 0
                opacity:        Svc.Battery.charging ? 1 : 0
                Behavior on scale   { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
            Text {
                text:           Svc.Battery.percent + "%"
                font.family:    Theme.textFont
                font.pixelSize: 30
                font.weight:    700
                color:          parent.parent.accentColour
            }
        }
    }

    Contents {
        id: base
        anchors { fill: parent; margins: Theme.padCard + 2 }
        accentColour:  Theme.accent
        textColour:    Theme.fgMain
        subTextColour: Theme.fgMuted
    }

    // ── FILL ──────────────────────────────────────────────────────────────────
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * root.level
        radius: 6
        color:  Theme.accent
        clip:   true

        Contents {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: base.anchors.margins }
            height:        base.height
            accentColour:  Theme.fgOnAccent
            textColour:    Theme.fgOnAccent
            subTextColour: Qt.alpha(Theme.fgOnAccent, 0.75)
        }
    }
}
