import QtQuick
import Quickshell
import Quickshell.Hyprland
import "services" as Svc
import "modules/bar" as BarModule
import "modules/spotlight" as SpotlightModule
import "modules/osd" as OsdModule
import "modules/notifications" as NotificationsModule
import "modules/dashboard" as DashboardModule
import "modules/calendar" as CalendarModule
import "modules/settings"

// shell.qml — entry point: creates every module window and the global shortcuts
// (bound in Hyprland as `quickshell:<name>`), and wires the bar and the Dashboard
// to Settings and the calendar menu.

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
    DashboardModule.Dashboard           { id: dashboard }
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

        function onRequestSettingsOpen(tabIndex) {
            settingsWindow.openTab(tabIndex)
        }
    }

    Connections {
        target: dashboard

        function onSettingsRequested() {
            settingsWindow.toggle()
        }

        function onCalendarRequested(dateStr) {
            const d = new Date(dateStr + "T12:00:00")
            calendarMenu.viewMonth    = new Date(d.getFullYear(), d.getMonth(), 1)
            calendarMenu.selectedDate = dateStr
            calendarMenu.visible      = true
        }
    }
}
