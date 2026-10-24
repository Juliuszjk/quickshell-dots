import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import "../../theme.js" as Theme

// SettingsWindow — the Settings window (title `quickshell-settings`, matched by a
// Hyprland window rule). `qs ipc call settings open <tab>` / `toggle`. The body is
// created when the window opens and destroyed when it closes.

Window {
    id: rootWindow
    width: 1500
    height: 1000
    title: "quickshell-settings"
    color: "transparent"
    flags: Qt.Window | Qt.FramelessWindowHint
    visible: false

    // Opens the window on a specific sidebar tab:
    //   0=Quickshell  1=Network  2=Bluetooth  3=Audio  4=Display
    function openTab(index) {
        visible = true
        contentLoader.item.sidebar.navigateTo(index)
        requestActivate()
    }

    function toggle() {
        if (visible) visible = false
        else openTab(0)  // always reset to Quickshell tab
    }

    // From a terminal: `qs ipc call settings open 1` / `qs ipc call settings toggle`
    IpcHandler {
        target: "settings"
        function open(tab: int): void { rootWindow.openTab(tab) }
        function toggle(): void       { rootWindow.toggle() }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bgCard
        radius: Theme.radiusOuter
        border.color: Theme.border
        border.width: 1

        Loader {
            id: contentLoader
            anchors.fill: parent
            anchors.margins: Theme.padCard
            active: rootWindow.visible
            sourceComponent: Content { }
        }
    }
}
