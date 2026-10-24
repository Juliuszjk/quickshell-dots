import QtQuick
import Quickshell
import Quickshell.Wayland
import "."
import "../../services" as Svc

// NotificationPopup — overlay PanelWindow hosting the live popup stack. It is
// mapped only while popups exist, not as an empty surface the whole time.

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

    // Bound to the model, not the hidden ListView (which doesn't update its count
    // while the window is unmapped), and kept until the last popup has rolled up:
    // unmapped at once, Hyprland's fade-out left a blurred ghost of the card
    visible: Svc.NotificationService.popupModel.count > 0 || content.implicitHeight > 0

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
