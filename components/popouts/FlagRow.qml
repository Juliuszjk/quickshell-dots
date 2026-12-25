import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme.js" as Theme
import "../controls"

// FlagRow — one Hyprland on/off option (icon, label, description, Toggle). Reads
// and writes the value through `ctx` (DisplayRoot), live unless it needs a restart.

Rectangle {
    id: fr

    required property var ctx
    required property var flag   // an entry of DisplayRoot's *FlagsMap: { prop, p, icon, label, desc, restart }

    readonly property bool isOn: ctx[flag.prop]

    Layout.fillWidth: true

    height: 62
    radius: 12
    color: Theme.subtleFill
    border.width: 1
    border.color: isOn
                  ? Qt.alpha(Theme.accent, 0.25)
                  : "transparent"
    Behavior on border.color { ColorAnimation { duration: 150 } }

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        spacing: 10

        Label {
            text: fr.flag.icon
            font.family: Theme.iconFont
            font.pixelSize: 20
            color: fr.isOn ? Theme.accent : Theme.fgMuted
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Label {
                text: fr.flag.label
                font.family: Theme.textFont
                font.pixelSize: 14
                font.weight: 800
                color: Theme.fgMain
            }
            Label {
                text: fr.flag.desc
                font.family: Theme.textFont
                font.pixelSize: 11
                color: Theme.fgMuted
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }

        Toggle {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            checked: fr.isOn
            onToggled: {
                const on = !fr.isOn, file = ctx.options.find(o => o.prop === fr.flag.prop).file
                ctx[fr.flag.prop] = on
                if (fr.flag.restart) ctx.confOnly(fr.flag.p, on ? 1 : 0, file)
                else                 ctx.hyprSetLive(fr.flag.p, on ? 1 : 0, file)
            }
        }
    }
}
