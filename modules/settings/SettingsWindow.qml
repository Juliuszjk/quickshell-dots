import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import "../../theme.js" as Theme
import "../../utils"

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

    // The fill is square on purpose: Hyprland rounds and blurs the window itself
    // (rules.lua, rounding 20), so fill and blur share one edge; a rounded fill
    // left a light seam between the two. The outline is drawn on top, on that edge.
    Rectangle {
        anchors.fill: parent
        color: Colors.bg

        Loader {
            id: contentLoader
            anchors.fill: parent
            anchors.margins: Theme.padCard
            active: rootWindow.visible
            sourceComponent: Content { }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius:       20
        color:        "transparent"
        border.width: 1
        border.color: Theme.border
    }
}
