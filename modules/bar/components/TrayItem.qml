import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell.Services.SystemTray
import "../../../services" as Svc

// TrayItem — one tray icon: left click activates the app, right click its
// secondary action, middle click pins / unpins it (Svc.TrayPins); hovering opens
// its menu in the shared TrayMenu. Tray puts every item in both its rows and
// each shows only in the matching one (`pinnedRow`).

Item {
    id: root

    required property var modelData
    property var sharedTrayMenu
    property var hiddenItems: []
    property bool pinnedRow: false

    property bool isHidden: !modelData ? false : hiddenItems.some(item =>
        (modelData.id || "").toLowerCase().includes(item) ||
        (modelData.title || "").toLowerCase().includes(item)
    ) || Svc.TrayPins.isPinned(modelData.id) !== pinnedRow

    width: isHidden ? 0 : 20
    height: 34
    visible: !isHidden

    scale: itemMouse.pressed ? 0.96 : (itemHover.hovered ? 1.10 : 1.0)
    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }

    HoverHandler {
        id: itemHover
        onHoveredChanged: {
            if (!modelData) return
            if (hovered) {
                sharedTrayMenu.cancelClose()
                if (modelData.hasMenu) {
                    sharedTrayMenu.menuHandle = modelData.menu
                    sharedTrayMenu.targetItem = root
                } else {
                    sharedTrayMenu.targetItem = null
                }
            }
        }
    }

    Image {
        id: trayImg
        anchors.centerIn: parent
        width: 20
        height: 20
        source: modelData ? modelData.icon : ""
        sourceSize: Qt.size(64, 64)
        smooth: true
        antialiasing: true
    }

    DropShadow {
        anchors.fill: trayImg
        source: trayImg
        horizontalOffset: 0
        verticalOffset: 1
        radius: 4
        samples: 9
        color: Qt.rgba(0, 0, 0, 0.4)
        antialiasing: true
        cached: true
    }

    MouseArea {
        id: itemMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: (mouse) => {
            if (!modelData) return
            if (mouse.button === Qt.LeftButton)        modelData.activate()
            else if (mouse.button === Qt.MiddleButton) Svc.TrayPins.toggle(modelData.id)
            else                                       modelData.secondaryActivate()
        }
    }
}
