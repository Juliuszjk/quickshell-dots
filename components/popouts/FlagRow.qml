import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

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
    color: ctx.shell.cBgAlt
    border.width: 1
    border.color: isOn
                  ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.25)
                  : "transparent"
    Behavior on border.color { ColorAnimation { duration: 150 } }

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        spacing: 10

        Label {
            text: fr.icon
            font.family: ctx.shell.fontIcon
            font.pixelSize: 20
            color: fr.isOn ? ctx.shell.cPrimary : ctx.shell.cMuted
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Label {
                text: fr.label
                font.family: ctx.shell.fontText
                font.pixelSize: 14
                font.weight: 800
                color: ctx.shell.cFg
            }
            Label {
                text: fr.desc
                font.family: ctx.shell.fontText
                font.pixelSize: 11
                color: ctx.shell.cMuted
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
                   ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.95)
                   : Qt.rgba(1, 1, 1, 0.08)
            border.width: 1
            border.color: fr.isOn
                          ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.55)
                          : ctx.shell.cBorder
            Behavior on color { ColorAnimation { duration: 180 } }

            Rectangle {
                width: 18
                height: 18
                radius: 9
                color: ctx.shell.cCard
                anchors.verticalCenter: parent.verticalCenter
                x: fr.isOn ? tog.width - width - 3 : 3
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    ctx.shell.focusCard()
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
