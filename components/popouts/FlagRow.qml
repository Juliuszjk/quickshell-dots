import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme.js" as Theme
import "../controls"

// FlagRow — one Hyprland on/off option (icon, label, description, Toggle). Reads
// and writes the value through `ctx` (DisplayRoot), live or config-only.

Rectangle {
    id: fr

    property var ctx
    property string propName: ""
    property string hyprPath: ""
    property string confFile: ""
    property bool liveApply: true
    property string icon: ""
    property string label: ""
    property string desc: ""

    readonly property bool isOn: ctx.getFlagValue(propName)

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
            text: fr.icon
            font.family: Theme.iconFont
            font.pixelSize: 20
            color: fr.isOn ? Theme.accent : Theme.fgMuted
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Label {
                text: fr.label
                font.family: Theme.textFont
                font.pixelSize: 14
                font.weight: 800
                color: Theme.fgMain
            }
            Label {
                text: fr.desc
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
                const nv = !fr.isOn
                ctx.setFlagValue(fr.propName, nv)
                const vi = nv ? 1 : 0
                if (fr.liveApply) ctx.hyprSetLive(fr.hyprPath, vi, fr.confFile)
                else ctx.confOnly(fr.hyprPath, vi, fr.confFile)
            }
        }
    }
}
