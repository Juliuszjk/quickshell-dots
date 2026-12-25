pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc

// Tray — system tray icons (minus `hidden`), sharing one TrayMenu. Pinned
// icons (Svc.TrayPins) always show, with a "⋯" button on their right; a click
// on it slides the rest out to the left (the right side of the bar is anchored
// right, so the pill grows that way), folding back after the pointer leaves.

Item {
    id: root

    property Item overlay: null   // Bar's menu layer, where the dropdown is drawn

    property bool expanded: false

    readonly property var hidden: ["spotify"]
    readonly property var items: SystemTray.items.values.filter(it =>
        !hidden.some(h => ((it.id || "") + "\n" + (it.title || "")).toLowerCase().includes(h)))
    readonly property var unpinned: items.filter(it => !Svc.TrayPins.isPinned(it.id))

    implicitWidth: trayContainer.width
    implicitHeight: trayContainer.height

    TrayMenu {
        id: sharedTrayMenu
        trayItem: trayContainer
        overlay:  root.overlay
    }

    // Folds back once the pointer has left (and no menu is open)
    Timer {
        id: foldTimer
        interval: 2000
        onTriggered: if (!sharedTrayMenu.isVisible) root.expanded = false
    }

    Rectangle {
        id: trayContainer
        height: 34
        width: trayRow.implicitWidth + 16
        color: "transparent"

        // Same colour as the other pills; while the dropdown is shown it draws
        // this background as part of its shape
        Rectangle {
            anchors.fill: parent
            radius:  height / 2
            color:   Svc.BarStyle.pillBg
            visible: !sharedTrayMenu.isVisible
        }

        HoverHandler {
            onHoveredChanged: {
                if (!hovered) {
                    sharedTrayMenu.scheduleClose()
                    if (root.expanded) foldTimer.restart()
                } else {
                    sharedTrayMenu.cancelClose()
                    foldTimer.stop()
                }
            }
        }

        Row {
            id: trayRow
            anchors.centerIn: parent
            spacing: 8

            // Hidden once folded, so its icons can't catch the pointer under the pins
            Item {
                visible: root.unpinned.length > 0 && (root.expanded || width > 0.5)
                width:   root.expanded ? unpinnedRow.implicitWidth : 0
                height:  34
                clip:    true
                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }

                Row {
                    id: unpinnedRow
                    anchors.right: parent.right
                    spacing: 10
                    opacity: root.expanded ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }

                    Repeater {
                        model: ScriptModel { values: root.unpinned }
                        delegate: TrayItem { sharedTrayMenu: sharedTrayMenu }
                    }
                }
            }

            // ── PINNED ────────────────────────────────────────────────────────
            Row {
                spacing: 10

                Repeater {
                    model: ScriptModel { values: root.items.filter(it => Svc.TrayPins.isPinned(it.id)) }
                    delegate: TrayItem { sharedTrayMenu: sharedTrayMenu }
                }
            }

            // ── MORE ──────────────────────────────────────────────────────────
            Item {
                visible: root.unpinned.length > 0
                width:   20
                height:  34

                Text {
                    anchors.centerIn: parent
                    text:           "󰇘"
                    font.family:    Theme.iconFont
                    font.pixelSize: 16
                    color:          moreArea.containsMouse || root.expanded ? Theme.accent : Theme.fgMuted
                    rotation:       root.expanded ? 90 : 0
                    Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                    Behavior on color    { ColorAnimation { duration: 150 } }
                }

                MouseArea {
                    id: moreArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked:    root.expanded = !root.expanded
                }
            }
        }
    }
}
