import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

// Wrapper — overlay PanelWindow hosting the live popup stack.

PanelWindow {
    id: win

    readonly property int popupW:      300
    readonly property int marginTop:   8
    readonly property int marginRight: 10

    anchors.top:   true
    anchors.right: true
    margins.top:   win.marginTop
    margins.right: win.marginRight

    implicitWidth:  content.popupWidth
    implicitHeight: content.implicitHeight

    color: "transparent"
    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.namespace:     "notif-popups"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    PopupContent {
        id: content
        anchors.fill: parent
        popupWidth: win.popupW
    }
}
