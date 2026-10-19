import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ListView {
    required property var ctx

    Layout.fillWidth: true
    clip: true
    model: ctx.outputModel
    spacing: 8
    ScrollBar.vertical: ScrollBar { active: true; width: 4 }

    delegate: AudioItemDelegate { ctx: ListView.view.ctx; type: "sink" }
}
