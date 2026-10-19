import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../theme.js" as Theme

RowLayout {
    id: root

    required property var engine

    spacing: 6

    Label {
        text: engine.loading ? "󰑖" : (engine.errorMsg !== "" ? "󰅙" : "󰄳")
        font.family: Theme.iconFont
        font.pixelSize: 14
        color: engine.loading ? Theme.accent
             : engine.errorMsg !== "" ? Theme.accentRed
             : Qt.alpha(Theme.fgMain, 0.4)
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
        font.family: Theme.textFont
        font.pixelSize: 11
        color: engine.errorMsg !== ""
               ? Theme.accentRed
               : Qt.alpha(Theme.fgMain, 0.4)
        Layout.fillWidth: true
        elide: Text.ElideRight
    }
    Rectangle {
        width: 26; height: 26; radius: 6
        color: syncMa.containsMouse
               ? Qt.alpha(Theme.accent, 0.15)
               : "transparent"
        Label {
            anchors.centerIn: parent
            text: "󰑖"
            font.family: Theme.iconFont
            font.pixelSize: 13
            color: Theme.accent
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
