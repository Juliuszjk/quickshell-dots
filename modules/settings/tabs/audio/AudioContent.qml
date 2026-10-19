import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../../components/popouts"

ColumnLayout {
    required property var ctx

    spacing: 14

    Label {
        text: "Audio Center"
        font.family: ctx.shell.fontText
        font.pixelSize: 20
        font.weight: 800
        color: ctx.shell.cFg
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        MenuTab { shell: ctx.shell; text: "Playback"; active: ctx.currentTab === 0; onClicked: ctx.currentTab = 0; Layout.fillWidth: true }
        MenuTab { shell: ctx.shell; text: "Output"; active: ctx.currentTab === 1; onClicked: ctx.currentTab = 1; Layout.fillWidth: true }
        MenuTab { shell: ctx.shell; text: "Input"; active: ctx.currentTab === 2; onClicked: ctx.currentTab = 2; Layout.fillWidth: true }
    }

    Rectangle { Layout.fillWidth: true; height: 1; color: ctx.shell.cBorder; opacity: 0.7 }

    PlaybackTab { ctx: parent.ctx; visible: ctx.currentTab === 0; Layout.fillWidth: true }
    OutputTab { ctx: parent.ctx; visible: ctx.currentTab === 1; Layout.fillWidth: true }
    AudioInputTab { ctx: parent.ctx; visible: ctx.currentTab === 2; Layout.fillWidth: true }

    AudioFooter { ctx: parent.ctx; Layout.fillWidth: true }
}
