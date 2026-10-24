import QtQuick
import Quickshell
import Quickshell.Wayland
import "."

// NotificationPopup — overlay PanelWindow hosting the pills-style popup stack.
// When the bar shows the popups itself (merged styles, NotificationPanel),
// shell.qml turns this off (`active`). It is mapped only while cards exist
// (including ones still animating out), at a fixed height so it never resizes
// mid-animation; the mask keeps it click-through below the cards.

PanelWindow {
    id: win

    property bool active: true

    anchors.top:   true
    anchors.right: true

    implicitWidth:  content.implicitWidth
    implicitHeight: 640

    visible: content.feed.cards.count > 0

    mask: Region { item: hitArea }

    color: "transparent"
    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.namespace:     "notif-popups"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    PopupContent {
        id: content
        anchors.fill: parent
        active: win.active
    }

    Item {
        id: hitArea
        width:  parent.width
        height: content.contentH + 8
    }
}
