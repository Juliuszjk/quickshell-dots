import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../shared"
import "../tools"

// ToolsTab — screenshots and screen recording (one card with a switch, the
// newest shots or recordings below it) and quick settings that otherwise sit
// deep in Settings: keep awake, sound devices, refresh rate, Focus mode, mic,
// Night Light, battery care, touchpad and Fn lock. Anything that picks from the
// screen runs after the drawer has closed (afterClose), so it isn't in the shot.

RowLayout {
    id: root

    property bool active: true
    property real maxHeight: 500   // the Dashboard tab's height

    signal afterClose(var fn)

    implicitHeight: Math.max(root.maxHeight, side.implicitHeight)
    spacing: Theme.gapCard

    onActiveChanged: if (active) Svc.Laptop.refresh()
    Component.onCompleted: Svc.Laptop.refresh()

    // ── CAPTURE ───────────────────────────────────────────────────────────────
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 560
        spacing: Theme.gapCard

        CaptureCard {
            id: capture
            Layout.fillWidth: true
            onShotRequested: (action, scope) => root.afterClose(() =>
                Quickshell.execDetached(["qs", "ipc", "call", "picker", "openMode", action, scope]))
            onColourRequested: root.afterClose(() =>
                Quickshell.execDetached([Quickshell.shellDir + "/scripts/picker"]))
            onRecordRequested: scope => root.afterClose(() => {
                if (scope === "screen")
                    Svc.ScreenRecorder.start("screen:" + (Hyprland.focusedMonitor?.name ?? ""))
                else
                    Quickshell.execDetached(["qs", "ipc", "call", "picker", "openMode", "record", scope])
            })
        }

        Tile {
            Layout.fillWidth: true
            Layout.fillHeight: true

            RowLayout {
                id: recentHeader
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16; topMargin: 12 }
                Text {
                    Layout.fillWidth: true
                    text: capture.mode === "shot" ? "Recent screenshots" : "Recent recordings"
                    font.family: Theme.textFont; font.pixelSize: 11; font.weight: 700
                    font.letterSpacing: 0.6; font.capitalization: Font.AllUppercase
                    color: Qt.alpha(Theme.fgMain, 0.62)
                }
                Chip {
                    text: "Open folder"
                    icon: "󰝰"
                    // yazi in a floating kitty (rules.lua: class yazi-float). The folder is
                    // read now: the tab is gone by the time the drawer has closed
                    onClicked: {
                        const dir = capture.mode === "shot" ? Quickshell.env("HOME") + "/Pictures/Screenshots"
                                                            : Svc.ScreenRecorder.folder
                        root.afterClose(() => Quickshell.execDetached(["env", "-u", "MALLOC_CONF", "kitty", "--class", "yazi-float", "-e", "yazi", dir]))
                    }
                }
            }

            RecentShots {
                visible: capture.mode === "shot"
                anchors { left: parent.left; right: parent.right; top: recentHeader.bottom; bottom: parent.bottom
                          leftMargin: 16; rightMargin: 6; topMargin: 10; bottomMargin: 6 }
            }
            RecentRecordings {
                visible: capture.mode === "rec"
                anchors { left: parent.left; right: parent.right; top: recentHeader.bottom; bottom: parent.bottom
                          leftMargin: 8; rightMargin: 8; topMargin: 8; bottomMargin: 8 }
            }
        }
    }

    // ── QUICK SETTINGS ────────────────────────────────────────────────────────
    ColumnLayout {
        id: side
        Layout.preferredWidth: 300
        Layout.fillHeight: true
        spacing: Theme.gapCard

        KeepAwakeTile { Layout.fillWidth: true }
        SoundTile     { Layout.fillWidth: true }
        RefreshTile   { Layout.fillWidth: true }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 8
            columnSpacing: 8

            QuickToggle {
                Layout.fillWidth: true
                icon: "󰋱"; label: "Focus mode"
                on: Svc.FocusMode.active
                detail: on ? "Bar hidden, no gaps" : "Off · Super + H"
                onClicked: Svc.FocusMode.toggle()
            }
            QuickToggle {
                Layout.fillWidth: true
                icon: on ? "󰍭" : "󰍬"; label: "Microphone"
                on: Svc.Audio.micMuted
                detail: on ? "Muted" : "On"
                onClicked: Svc.Audio.toggleMute(Svc.Audio.source)
            }
            QuickToggle {
                Layout.fillWidth: true
                icon: Svc.Toasts.nightIcons[Svc.NightLight.mode] ?? Svc.Toasts.nightIcons[0]; label: "Night Light"
                on: Svc.NightLight.mode > 0
                detail: Svc.NightLight.modes[Svc.NightLight.mode]?.label ?? ""
                onClicked: Svc.NightLight.cycle()
            }
            QuickToggle {
                Layout.fillWidth: true
                visible: Svc.Laptop.hasAcpi
                icon: "󱈏"; label: "Battery care"
                on: Svc.Laptop.batteryCare
                detail: on ? "Stops at ~80%" : "Charges to 100%"
                onClicked: Svc.Laptop.setBatteryCare(!on)
            }
            QuickToggle {
                Layout.fillWidth: true
                icon: "󰝁"; label: "Touchpad"
                on: Svc.Laptop.touchpad
                detail: on ? "On" : "Off"
                onClicked: Svc.Laptop.setTouchpad(!on)
            }
            QuickToggle {
                Layout.fillWidth: true
                visible: Svc.Laptop.hasAcpi
                icon: "󰌌"; label: "Fn lock"
                on: Svc.Laptop.fnLock
                detail: on ? "F1–F12 without Fn" : "Media keys first"
                onClicked: Svc.Laptop.setFnLock(!on)
            }
        }

        Item { Layout.fillHeight: true }
    }
}
