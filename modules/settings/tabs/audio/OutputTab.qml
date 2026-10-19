import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../../../services" as Svc

// OutputTab — list of audio output devices.

ListView {
    id: list
    required property var ctx

    Layout.fillWidth: true
    clip: true
    model: ScriptModel { values: Svc.Audio.sinks }
    spacing: 8
    ScrollBar.vertical: ScrollBar { active: true; width: 4 }

    delegate: AudioItemDelegate { ctx: list.ctx; type: "sink" }
}
