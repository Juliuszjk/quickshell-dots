import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme.js" as Theme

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
    color: Theme.bgCard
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

        Rectangle {
            id: tog
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.preferredWidth: 46
            Layout.preferredHeight: 24
            radius: 12
            color: fr.isOn
                   ? Qt.alpha(Theme.accent, 0.95)
                   : Qt.rgba(1, 1, 1, 0.08)
            border.width: 1
            border.color: fr.isOn
                          ? Qt.alpha(Theme.accent, 0.55)
                          : Theme.border
            Behavior on color { ColorAnimation { duration: 180 } }

            Rectangle {
                width: 18
                height: 18
                radius: 9
                color: Theme.bgCard
                anchors.verticalCenter: parent.verticalCenter
                x: fr.isOn ? tog.width - width - 3 : 3
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const nv = !fr.isOn
                    ctx.setFlagValue(fr.propName, nv)
                    const vi = nv ? 1 : 0
                    if (fr.liveApply) ctx.hyprSetLive(fr.hyprPath, vi, fr.confFile)
                    else ctx.confOnly(fr.hyprPath, vi, fr.confFile)
                }
            }
        }
    }
}
