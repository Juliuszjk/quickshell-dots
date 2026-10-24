import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../components" as Lib
import "../shared"

// KeepAwakeTile — Svc.KeepAwake: a switch and how long (30 min, 1 h, 2 h,
// until turned off); the tile takes the accent tint while it's on.

Tile {
    id: root

    readonly property bool on: Svc.KeepAwake.active

    implicitHeight: col.implicitHeight + 28
    color: on ? Qt.alpha(Theme.accent, 0.12) : Theme.subtleFill
    Behavior on color { ColorAnimation { duration: 200 } }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 40; Layout.preferredHeight: 40
                radius: 20
                color: root.on ? Theme.accent : Theme.subtleFillHover
                Text { anchors.centerIn: parent; text: "󰛊"; font.family: Theme.iconFont; font.pixelSize: 19; color: root.on ? Theme.fgOnAccent : Theme.fgMain }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: "Keep awake"; font.family: Theme.textFont; font.pixelSize: 14; font.weight: 800; color: Theme.fgMain }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    text: !root.on ? "Screen dims and locks"
                        : Svc.KeepAwake.minutes === 0 ? "On until you turn it off"
                        : "On for " + Svc.KeepAwake.leftMin + " more min"
                    font.family: Theme.textFont; font.pixelSize: 12; color: Theme.fgMuted
                }
            }
            Lib.Toggle {
                checked: root.on
                onToggled: Svc.KeepAwake.toggle()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: [{ m: 30, l: "30 min" }, { m: 60, l: "1 h" }, { m: 120, l: "2 h" }, { m: 0, l: "∞" }]
                delegate: Chip {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.l
                    on:   root.on && Svc.KeepAwake.minutes === modelData.m
                    onClicked: Svc.KeepAwake.set(modelData.m)
                }
            }
        }
    }
}
