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
import "modules/areapicker" as AreaPickerModule
import "modules/lock" as LockModule
import "modules/dictation" as DictationModule
import "modules/settings"

// shell.qml — entry point: creates every module window and the global shortcuts
// (bound in Hyprland as `quickshell:<name>`), and wires the bar and the Dashboard
// to Settings and the calendar menu.

ShellRoot {
    id: root

    // Timers tick, ring and answer IPC with no view open, the calendar layers
    // sync at startup and SpotifyLibrary captures what Spotify plays (one short
    // process per track) before the Media tab is first opened, but a singleton
    // only exists once code reads it (an unread property binding doesn't count)
    Component.onCompleted: {
        Svc.Timers.now
        Svc.CalendarService.ready
        Svc.UsosService.ready
        Svc.SpotifyLibrary.contextUri
    }

    Loader {
        id: wpPickerLoader
        active: false
        source: "modules/wppicker/Picker.qml"
        onLoaded: {
            item.dismissed.connect(() => { wpPickerLoader.active = false })
        }
    }

    SpotlightModule.Spotlight           { id: spotlight }
    OsdModule.OsdWindow                 { id: osd }
    // Merged bar styles show popups in the bar itself (not while it's hidden or under fullscreen)
    NotificationsModule.NotificationPopup { id: notificationPopup; active: !mainBar.showsPopups }
    // Opens out of the bar's title tab (merged styles), else out of the top edge
    DashboardModule.Dashboard {
        id: dashboard
        tabW:     mainBar.titleW
        tabShown: !mainBar.hidden && Svc.BarStyle.merged
    }
    // Focus mode hides it, apart from a side revealed from the top edge
    BarModule.Bar {
        id: mainBar
        dashboardShown: dashboard.shown
        dictation:      dictation
    }
    BarModule.FrameZones                { active: mainBar.visible && Svc.BarStyle.frame }
    SettingsWindow                      { id: settingsWindow }
    AreaPickerModule.AreaPicker         { id: areaPicker }
    LockModule.Lock                     { id: lockScreen }
    // Speech to text: drag overlay, caption window, IPC `dictation`
    DictationModule.Dictation           { id: dictation }

    // The calendar menu exists only while it's shown, like the wallpaper picker
    Loader {
        id: calendarMenu
        active: false
        sourceComponent: CalendarModule.CalendarMenu {
            visible: false
            onVisibleChanged: if (!visible) Qt.callLater(calendarMenu.unloadIfHidden)
        }

        function unloadIfHidden() { if (item && !item.visible) active = false }
        function openAt(dateStr)  { active = true; item.openAt(dateStr) }
        function toggle() {
            if (active && item.visible) { item.visible = false; return }
            active = true
            item.visible = true
        }
    }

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
        name: "spotlightGif"
        description: "Open Spotlight in sticker (GIF) mode"
        onPressed: spotlight._show("gif")
    }

    GlobalShortcut {
        name: "calendarToggle"
        description: "Toggle calendar menu"
        onPressed: calendarMenu.toggle()
    }

    GlobalShortcut {
        name: "settingsToggle"
        description: "Open / close Settings"
        onPressed: settingsWindow.toggle()
    }

    GlobalShortcut {
        name: "wppicker"
        description: "Open wallpaper picker"
        onPressed: wpPickerLoader.active = true
    }

    GlobalShortcut {
        name: "focusModeToggle"
        description: "Toggle focus mode (hide bar, flat decorations)"
        onPressed: Svc.FocusMode.toggle()
    }

    // hypridle's lock_cmd and Super+L go through `loginctl lock-session` → IPC;
    // this is the direct route
    GlobalShortcut {
        name: "lock"
        description: "Lock the screen"
        onPressed: lockScreen.lock()
    }

    // Starts an area recording (picked in the area picker) or stops the running one
    GlobalShortcut {
        name: "recordToggle"
        description: "Start / stop a screen recording"
        onPressed: Svc.ScreenRecorder.recording ? Svc.ScreenRecorder.stop() : areaPicker.open("record", "area")
    }

    GlobalShortcut {
        name: "areaPicker"
        description: "Screenshot / OCR area picker"
        onPressed: areaPicker.open("")
    }

    // Non-consuming Hyprland binds on Caps_Lock / Num_Lock; the toast reads the LEDs
    GlobalShortcut {
        name: "lockKeys"
        description: "Caps / Num Lock pressed (toast)"
        onPressed: Svc.Toasts.checkLockKeys()
    }

    // The pinned caption window on its own (opens listening, or closes it)
    GlobalShortcut {
        name: "dictationWindow"
        description: "Open / close the dictation caption window"
        onPressed: dictation.toggleWindow()
    }

    Connections {
        target: mainBar

        function onRequestSettingsOpen(tabIndex) {
            settingsWindow.openTab(tabIndex)
        }

        function onRequestSpotlight(mode) { spotlight._show(mode) }
    }

    // A timer finishing closes the Dashboard; the bar's curtain comes down once
    // the drawer is gone
    Connections {
        target: Svc.Timers

        function onFinished(id) { if (dashboard.open) dashboard.hide() }
    }

    Connections {
        target: dashboard

        function onSettingsRequested() {
            settingsWindow.toggle()
        }

        function onCalendarRequested(dateStr) { calendarMenu.openAt(dateStr) }
    }
}
