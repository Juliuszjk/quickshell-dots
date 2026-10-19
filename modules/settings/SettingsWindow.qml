import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import "../../theme.js" as Theme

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
        contentItem.sidebar.navigateTo(index)
        visible = true
        requestActivate()
    }

    function toggle() {
        if (visible) visible = false
        else openTab(0)  // always reset to Quickshell tab
    }

    // qs ipc call openSettings 0  (called from BatteryHealthCard / other Hub widgets)
    IpcHandler {
        target: "openSettings"
        function handle(args) {
            rootWindow.openTab(parseInt(args[0]) || 0)
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bgCard
        radius: Theme.radiusOuter
        border.color: Theme.border
        border.width: 1

        Content {
            id: contentItem
            anchors.fill: parent
            anchors.margins: Theme.padCard
        }
    }
}
