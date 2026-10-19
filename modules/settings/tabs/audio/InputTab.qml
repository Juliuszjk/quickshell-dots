import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ListView {
    required property var ctx

    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    model: ctx.inputModel
    spacing: 8
    ScrollBar.vertical: ScrollBar { active: true; width: 4 }

    delegate: AudioItemDelegate { ctx: ListView.view.ctx; type: "source" }
}
