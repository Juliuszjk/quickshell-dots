import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../../../services" as Svc
import "../../../../theme.js" as Theme

// PlaybackTab — apps currently playing audio, each with its own volume.

Item {
    id: root
    required property var ctx
    property bool isMobile: false

    ListView {
        id: listView
        anchors.fill: parent
        clip: true
        model: ScriptModel { values: Svc.Audio.streams }
        spacing: 8
        
        ScrollBar.vertical: ScrollBar {
            id: vbar
            policy: ScrollBar.AsNeeded
            width: 12
            opacity: root.isMobile ? 1.0 : 0.0
            
            contentItem: Item {
                implicitWidth: 12
                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 2
                    radius: 1
                    color: Theme.outline
                    opacity: vbar.active ? 0.8 : 0.2
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
            }
            
            background: Item {}
        }

        delegate: AudioItemDelegate { ctx: root.ctx; type: "app" }
    }

    Label {
        anchors.centerIn: parent
        text: "No applications playing audio"
        font.family: Theme.textFont
        font.pixelSize: 14
        color: Theme.fgMuted
        visible: Svc.Audio.streams.length === 0
    }
}
