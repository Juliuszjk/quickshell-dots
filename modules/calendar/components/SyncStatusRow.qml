import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../services" as Svc

// SyncStatusRow — calendar sync state (syncing / error / last synced time) and a
// refresh button.

RowLayout {
    id: root


    spacing: 6

    Label {
        text: Svc.CalendarService.loading ? "󰑖" : (Svc.CalendarService.errorMsg !== "" ? "󰅙" : "󰄳")
        font.family: Theme.iconFont
        font.pixelSize: 14
        color: Svc.CalendarService.loading ? Theme.accent
             : Svc.CalendarService.errorMsg !== "" ? Theme.accentRed
             : Qt.alpha(Theme.fgMain, 0.4)
        RotationAnimator on rotation {
            running: Svc.CalendarService.loading
            from: 0; to: 360; duration: 1000; loops: Animation.Infinite
        }
    }
    Label {
        text: Svc.CalendarService.loading ? "Syncing…"
            : Svc.CalendarService.errorMsg !== "" ? Svc.CalendarService.errorMsg
            : Svc.CalendarService.lastRefresh
              ? "Synced " + Svc.CalendarService.lastRefresh.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })
              : "Not synced"
        font.family: Theme.textFont
        font.pixelSize: 11
        color: Svc.CalendarService.errorMsg !== ""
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
            enabled: !Svc.CalendarService.loading
            onClicked: Svc.CalendarService.refresh()
        }
    }
}
