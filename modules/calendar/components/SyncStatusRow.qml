import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: root

    required property var engine

    property color fg: "#ffffff"
    property color accent: "#89b4fa"
    property color red: "#f38ba8"
    property string fontText: "Inter"
    property string fontIcon: "JetBrainsMono Nerd Font"

    spacing: 6

    Label {
        text: engine.loading ? "󰑖" : (engine.errorMsg !== "" ? "󰅙" : "󰄳")
        font.family: root.fontIcon
        font.pixelSize: 14
        color: engine.loading ? root.accent
             : engine.errorMsg !== "" ? root.red
             : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.4)
        RotationAnimator on rotation {
            running: engine.loading
            from: 0; to: 360; duration: 1000; loops: Animation.Infinite
        }
    }
    Label {
        text: engine.loading ? "Syncing…"
            : engine.errorMsg !== "" ? engine.errorMsg
            : engine.lastRefresh
              ? "Synced " + engine.lastRefresh.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })
              : "Not synced"
        font.family: root.fontText
        font.pixelSize: 11
        color: engine.errorMsg !== ""
               ? root.red
               : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.4)
        Layout.fillWidth: true
        elide: Text.ElideRight
    }
    Rectangle {
        width: 26; height: 26; radius: 6
        color: syncMa.containsMouse
               ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.15)
               : "transparent"
        Label {
            anchors.centerIn: parent
            text: "󰑖"
            font.family: root.fontIcon
            font.pixelSize: 13
            color: root.accent
        }
        MouseArea {
            id: syncMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !engine.loading
            onClicked: engine.refresh()
        }
    }
}
