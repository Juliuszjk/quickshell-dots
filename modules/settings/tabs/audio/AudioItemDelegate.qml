import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../components/controls"
import "../../../../services" as Svc
import "../../../../utils"

// AudioItemDelegate — one audio device or app stream: name, default marker, mute
// button and volume slider (Pipewire node through Svc.Audio).

Rectangle {
    id: delRoot

    required property var ctx
    required property var modelData   // PwNode
    property string type: "sink"

    // The node goes null for a moment while a stream disappears, before the
    // delegate is destroyed, so every read is null-safe
    readonly property var    node:      modelData
    readonly property string name:      node?.name ?? ""
    readonly property string desc:      Svc.Audio.labelOf(node)
    readonly property bool   isDefault: node === Svc.Audio.sink || node === Svc.Audio.source
    readonly property bool   muted:     node?.audio?.muted ?? false
    readonly property int    vol:       Svc.Audio.volumeOf(node)

    width: ListView.view ? ListView.view.width : 0
    height: 72
    radius: 12
    color: Theme.subtleFill
    border.width: 1
    border.color: isDefault
                  ? Qt.alpha(Theme.accent, 0.3)
                  : "transparent"

    ColumnLayout {
        anchors { fill: parent; margins: 10 }
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                text: type === "app"
                      ? ctx.getAppIcon(desc)
                      : ctx.getSinkIcon(name, type === "sink")
                font.family: Icons.fontFor(text)
                font.pixelSize: 16
                color: isDefault ? Theme.accent : Theme.fgMuted
            }
            Label {
                text: desc
                font.family: Theme.textFont
                font.pixelSize: 14
                font.weight: 800
                color: Theme.fgMain
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Rectangle {
                visible: type !== "app"
                Layout.preferredWidth: 60
                Layout.minimumWidth: 60
                height: 20
                radius: 6
                color: isDefault
                       ? Qt.alpha(Theme.accent, 0.2)
                       : (defMouse.containsMouse ? Qt.alpha(Theme.fgMain, 0.1) : "transparent")
                border.width: 1
                border.color: isDefault
                              ? Qt.alpha(Theme.accent, 0.5)
                              : Theme.border

                Label {
                    anchors.centerIn: parent
                    text: isDefault ? "Default" : "Set"
                    font.family: Theme.textFont
                    font.pixelSize: 11
                    font.weight: 800
                    color: isDefault ? Theme.accent : Theme.fgMuted
                }

                MouseArea {
                    id: defMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Svc.Audio.setDefault(delRoot.node)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Mute toggle
            Rectangle {
                Layout.preferredWidth: 28
                Layout.minimumWidth: 28
                height: 28
                radius: 8
                color: muted
                       ? Qt.alpha(Theme.accentRed, muteMouse.containsMouse ? 0.25 : 0.15)
                       : Qt.alpha(Theme.fgMain, muteMouse.containsMouse ? 0.12 : 0.05)
                border.width: muted ? 1 : 0
                border.color: Qt.alpha(Theme.accentRed, 0.5)
                Behavior on color { ColorAnimation { duration: 120 } }

                Label {
                    anchors.centerIn: parent
                    text: muted
                          ? (type === "source" ? "󰍭" : "󰖁")
                          : (type === "source" ? "󰍬" : "󰕾")
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                    color: muted ? Theme.accentRed : Theme.fgMuted
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                MouseArea {
                    id: muteMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Svc.Audio.toggleMute(delRoot.node)
                }
            }

            TrackSlider {
                Layout.fillWidth: true
                value:     vol
                to:        Svc.Audio.maxVolume
                wheelStep: 5
                fillColor: muted ? Theme.fgMuted : Theme.accent
                trackColor: Qt.darker(Theme.bgCard, 1.2)
                trackHeight:       6
                trackHeightActive: 10
                onMoved: v => Svc.Audio.setVolume(delRoot.node, v)
            }

            Label {
                text: muted ? "Muted" : vol + "%"
                font.family: Theme.textFont
                font.pixelSize: 12
                font.weight: 800
                color: muted ? Theme.accentRed : Theme.fgMuted
                Layout.preferredWidth: 40
                Layout.minimumWidth: 40
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
