import QtQuick
import Quickshell
import Quickshell.Wayland
import "."

// Spotlight shell window — overlay launcher loaded by parent shell.qml.
// UI and logic live in modules/spotlight/Content.qml.
PanelWindow {
    id: root

    readonly property int    cardW:         640
    readonly property int    cardVOffset:  -100
    readonly property string sshWindowRule: "[float; size 900 600; center]"

    anchors { top: true; bottom: true; left: true; right: true }
    color:   "transparent"
    visible: false

    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.namespace:     "spotlight"

    Content {
        id: content
        anchors.fill:         parent
        spotlight:            root
        cardWidth:            root.cardW
        cardVerticalOffset:   root.cardVOffset
        sshWindowRule:        root.sshWindowRule
    }

    function _show(mode) { content.show(mode) }
    function _hide()     { content.hide() }

    Component.onCompleted: {}
}
