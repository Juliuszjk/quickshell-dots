import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../../../../components" as Lib
import "../../../../theme.js" as Theme

// Power menu grid — shown inside the hub header when the user expands the power section.
// Supports full keyboard navigation (arrows, Tab, Enter, Escape).
// Emits actionRequested(cmd, label) — the parent is responsible for executing the action.

FocusScope {
    id: root

    signal closeRequested()
    signal actionRequested(string action, string label)


    // ── COLOURS ───────────────────────────────────────────────────────────────
    readonly property color cText:      Theme.fgMain
    readonly property color cSubtle:    Theme.subtleFill
    readonly property color cHoverFill: Theme.subtleFillHover
    readonly property color cActive:    Theme.accent
    readonly property color cDanger:    Theme.accentRed

    // ── ACTIONS ───────────────────────────────────────────────────────────────
    // cmd values are handled by HubWindow.executeAction()
    readonly property var actions: [
        { label: "Lock",      icon: "",  cmd: "lock"      },
        { label: "Suspend",   icon: "",  cmd: "suspend"   },
        { label: "Logout",    icon: "",  cmd: "logout"    },
        { label: "Hibernate", icon: "󰤄", cmd: "hibernate" },
        { label: "Reboot",    icon: "",  cmd: "reboot"    },
        { label: "Shutdown",  icon: "",  cmd: "shutdown"  }
    ]

    // Danger actions get a red accent instead of the primary accent colour
    readonly property var dangerCmds: ["shutdown", "reboot"]

    // ── STATE ─────────────────────────────────────────────────────────────────
    implicitWidth:  parent ? parent.width : 320
    implicitHeight: layout.implicitHeight + 12

    property int    currentIndex: 0
    property string uptimeStr:    "..."

    // ── HELPERS ───────────────────────────────────────────────────────────────
    function mix(a, b, t) {
        return Qt.rgba(
            a.r + (b.r - a.r) * t,
            a.g + (b.g - a.g) * t,
            a.b + (b.b - a.b) * t,
            a.a + (b.a - a.a) * t
        )
    }

    function move(delta) {
        const next = currentIndex + delta
        currentIndex = Math.max(0, Math.min(root.actions.length - 1, next))
    }

    function triggerCurrent() {
        if (currentIndex < 0 || currentIndex >= root.actions.length) return
        const it = root.actions[currentIndex]
        root.actionRequested(it.cmd, it.label)
    }

    // ── UPTIME ────────────────────────────────────────────────────────────────
    Process {
        id: procUptime
        command: ["bash", "-lc", "uptime -p | sed -e 's/^up //g'"]
        running: true
        stdout: StdioCollector {
            onTextChanged: root.uptimeStr = text.trim()
        }
    }

    // ── KEYBOARD NAVIGATION ───────────────────────────────────────────────────
    focus:            true
    activeFocusOnTab: true

    Component.onCompleted: {
        currentIndex = 0
        forceActiveFocus()
    }

    Keys.onPressed: function(event) {
        switch (event.key) {
            case Qt.Key_Escape:
                root.closeRequested()
                event.accepted = true
                break
            case Qt.Key_Left:
                move(-1)
                event.accepted = true
                break
            case Qt.Key_Right:
                move(1)
                event.accepted = true
                break
            case Qt.Key_Up:
                move(-3)
                event.accepted = true
                break
            case Qt.Key_Down:
                move(3)
                event.accepted = true
                break
            case Qt.Key_Tab:
                move((event.modifiers & Qt.ShiftModifier) ? -1 : 1)
                event.accepted = true
                break
            case Qt.Key_Return:
            case Qt.Key_Enter:
                triggerCurrent()
                event.accepted = true
                break
        }
    }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        id: layout
        anchors { fill: parent; margins: 2 }
        spacing: 10

        // Uptime row
        RowLayout {
            Layout.fillWidth:  true
            Layout.alignment:  Qt.AlignHCenter
            spacing: 6

            Text {
                text:           "Uptime 󰔛"
                font.family:    Theme.iconFont
                font.pixelSize: 12
                color:          Qt.rgba(root.cText.r, root.cText.g, root.cText.b, 0.70)
            }
            Text {
                text:           root.uptimeStr
                font.family:    Theme.textFont
                font.pixelSize: 12
                font.weight:    600
                color:          Qt.rgba(root.cText.r, root.cText.g, root.cText.b, 0.70)
            }
        }

        // Action buttons grid
        GridLayout {
            columns:       3
            columnSpacing: 8
            rowSpacing:    8
            Layout.fillWidth: true

            Repeater {
                model: root.actions

                delegate: Rectangle {
                    id: btn
                    Layout.fillWidth:      true
                    Layout.preferredHeight: 62
                    radius: 12
                    color:  root.cSubtle

                    readonly property bool  selected:  index === root.currentIndex
                    readonly property bool  isDanger:  root.dangerCmds.includes(modelData.cmd)
                    readonly property color accentFor: isDanger ? root.cDanger : root.cActive

                    // Subtle hover fill
                    Rectangle {
                        anchors.fill: parent
                        radius:  btn.radius
                        color:   root.cHoverFill
                        opacity: hovered.hovered && !btn.selected ? 0.35 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }

                    // Accent tint overlay (hover + selected)
                    Rectangle {
                        anchors.fill: parent
                        radius:  btn.radius
                        color:   btn.accentFor
                        opacity: btn.selected ? 0.22 : (hovered.hovered ? 0.14 : 0.0)
                        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }

                    border.width: btn.selected ? 1 : 0
                    border.color: Qt.rgba(btn.accentFor.r, btn.accentFor.g, btn.accentFor.b, 0.75)

                    scale: tap.pressed ? 0.975 : 1.0
                    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

                    HoverHandler { id: hovered }

                    TapHandler {
                        id: tap
                        onTapped: {
                            root.currentIndex = index
                            root.actionRequested(modelData.cmd, modelData.label)
                        }
                        onPressedChanged: {
                            if (pressed) {
                                root.currentIndex = index
                                ripple.burst(point.position.x, point.position.y)
                            }
                        }
                    }

                    Lib.ClickRipple {
                        id:           ripple
                        anchors.fill: parent
                        color:        btn.accentFor
                        opacity:      0.16
                    }

                    // Icon + label
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 3

                        Text {
                            text:           modelData.icon
                            font.family:    Theme.iconFont
                            font.pixelSize: 22
                            color:          (btn.selected || hovered.hovered)
                                            ? root.mix(root.cText, btn.accentFor, 0.50)
                                            : root.cText
                            Layout.alignment: Qt.AlignHCenter
                        }
                        Text {
                            text:           modelData.label
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            font.weight:    650
                            color:          btn.selected
                                            ? root.mix(root.cText, btn.accentFor, 0.18)
                                            : Qt.rgba(root.cText.r, root.cText.g, root.cText.b,
                                                      hovered.hovered ? 0.92 : 0.72)
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }
                }
            }
        }

        // Collapse / close button
        Rectangle {
            Layout.fillWidth:      true
            Layout.preferredHeight: 20
            radius: 10
            color:  "transparent"

            HoverHandler { id: collapseHover; cursorShape: Qt.PointingHandCursor }
            TapHandler   { onTapped: root.closeRequested() }

            Text {
                anchors.centerIn: parent
                text:           ""
                font.family:    Theme.iconFont
                font.pixelSize: 16
                color:          root.cText
                opacity:        collapseHover.hovered
                                ? 0.85
                                : 0.55
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
        }
    }
}
