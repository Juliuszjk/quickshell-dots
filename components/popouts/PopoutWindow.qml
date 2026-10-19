import Quickshell
import Quickshell.Wayland
import QtQuick
import "../../theme.js" as Theme

PanelWindow {
    id: shell

    default property alias content: cardContent.data

    property string namespace: "popout"
    property string shortcutClose: "Esc"
    property int cardWidth: 390
    property alias menuCard: menuCard
    property alias cardContent: cardContent

    signal refreshRequested()

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: true

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.namespace: shell.namespace

    focusable: true

    readonly property color cBg: Theme.bgPanel
    readonly property color cBgAlt: Theme.bgItem
    readonly property color cCard: Theme.bgCard
    readonly property color cFg: Theme.fgMain
    readonly property color cMuted: Theme.fgMuted
    readonly property color cBorder: Theme.border
    readonly property color cPrimary: Theme.accent
    readonly property color cRed: Theme.accentRed

    readonly property string fontText: "Inter"
    readonly property string fontIcon: "JetBrainsMono Nerd Font"

    Shortcut {
        sequence: shell.shortcutClose
        onActivated: Qt.quit()
    }

    onVisibleChanged: {
        if (visible) {
            menuCard.forceActiveFocus()
            shell.refreshRequested()
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: Qt.quit()
    }

    Rectangle {
        id: menuShadow
        width:  menuCard.width
        height: menuCard.height
        x:      menuCard.x
        y:      menuCard.y + 18
        radius: 14
        color:  Qt.rgba(0, 0, 0, 0.45)
        z:      menuCard.z - 1
    }

    Rectangle {
        id: menuCard
        width: shell.cardWidth
        color: shell.cCard
        radius: 14
        border.width: 1
        border.color: shell.cBorder
        clip: true
        focus: true

        x: (Screen.width - shell.cardWidth) / 2
        y: 44

        MouseArea {
            anchors.fill: parent
            onClicked: menuCard.forceActiveFocus()
        }

        Item {
            id: cardContent
            anchors.fill: parent
        }
    }

    function focusCard() {
        menuCard.forceActiveFocus()
    }
}
