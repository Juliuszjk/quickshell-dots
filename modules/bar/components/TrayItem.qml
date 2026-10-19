import QtQuick
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Quickshell.Services.SystemTray

// TrayItem — one tray icon: left click activates the app, right click opens its
// menu in the shared TrayMenu.

Item {
    id: root

    required property var modelData
    property var sharedTrayMenu
    property var hiddenItems: []

    property bool isHidden: !modelData ? false : hiddenItems.some(item =>
        (modelData.id || "").toLowerCase().includes(item) ||
        (modelData.title || "").toLowerCase().includes(item)
    )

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
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (mouse) => {
            if (!modelData) return
            if (mouse.button === Qt.LeftButton) {
                modelData.activate()
            } else {
                modelData.secondaryActivate()
            }
        }
    }
}
