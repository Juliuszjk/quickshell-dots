import QtQuick
import Quickshell
import Quickshell.Hyprland
import "services" as Svc
import "modules/bar" as BarModule
import "modules/spotlight" as SpotlightModule
import "modules/osd" as OsdModule
import "modules/notifications" as NotificationsModule
import "modules/hub" as HubModule
import "modules/calendar" as CalendarModule
import "modules/settings"

// shell.qml — entry point: creates every module window and the global shortcuts
// (bound in Hyprland as `quickshell:<name>`), and wires the bar to Hub and Settings.

ShellRoot {
    id: root

    Loader {
        id: wpPickerLoader
        active: false
        source: "modules/wppicker/Picker.qml"
        onLoaded: {
            item.closed.connect(() => { wpPickerLoader.active = false })
        }
    }

    SpotlightModule.Spotlight           { id: spotlight }
    OsdModule.OsdWindow                 { id: osd }
    NotificationsModule.NotificationPopup { id: notificationPopup }
    HubModule.HubWindow                 { id: hub; visible: false }
    CalendarModule.CalendarMenu         { id: calendarMenu; visible: false }
    BarModule.Bar                       { id: mainBar; visible: !Svc.FocusMode.active }
    SettingsWindow                      { id: settingsWindow }

    GlobalShortcut {
        name: "spotlightToggle"
        description: "Open Spotlight launcher"
        onPressed: spotlight.visible ? spotlight._hide() : spotlight._show("")
    }

    GlobalShortcut {
        name: "spotlightClipboard"
        description: "Open Spotlight in clipboard mode"
        onPressed: spotlight._show("clipboard")
    }

    GlobalShortcut {
        name: "calendarToggle"
        description: "Toggle calendar menu"
        onPressed: calendarMenu.visible = !calendarMenu.visible
    }

    GlobalShortcut {
        name: "wppicker"
        description: "Open wallpaper picker"
        onPressed: wpPickerLoader.active = true
    }

    GlobalShortcut {
        name: "settingsToggle"
        description: "Toggle Settings window"
        onPressed: settingsWindow.toggle()
    }

    GlobalShortcut {
        name: "focusModeToggle"
        description: "Toggle focus mode (hide bar, flat decorations)"
        onPressed: Svc.FocusMode.toggle()
    }

    Connections {
        target: mainBar

        function onRequestHubToggle() {
            if (spotlight.visible) spotlight._hide()
            hub.visible = !hub.visible
        }

        function onRequestSettingsOpen(tabIndex) {
            settingsWindow.openTab(tabIndex)
        }
    }

    Connections {
        target: hub

        function onSettingsRequested() {
            settingsWindow.toggle()
        }
    }
}
