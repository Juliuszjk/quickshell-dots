import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../../../services" as Svc

// InputTab — list of audio input devices (microphones).

ListView {
    id: list
    required property var ctx

    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    model: ScriptModel { values: Svc.Audio.sources }
    spacing: 8
    ScrollBar.vertical: ScrollBar { active: true; width: 4 }

    delegate: AudioItemDelegate { ctx: list.ctx; type: "source" }
}
