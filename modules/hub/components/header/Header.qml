import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Quickshell
import "../../../../components" as Lib
import "../../../../services" as Svc
import "../../../../theme.js" as Theme

// Header — top section of the Hub panel.
// Shows: circular profile picture, username, CPU/RAM chips, and a power button.
// Power button expands a PowerMenuGrid below the header row (animated).
// CPU usage is calculated from /proc/stat diffs between consecutive polls.

Item {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    property bool   active:       true
    property string profileName:  Svc.Private.profileName

    readonly property var cmds: ({
        cpu: ["bash", "-lc", "grep 'cpu ' /proc/stat"],
        ram: ["bash", "-lc", "awk '/MemTotal/ {t=$2} /MemAvailable/ {a=$2} END{ if(t>0) print int((t-a)/t*100)\"%\" }' /proc/meminfo"]
    })

    readonly property var intervals: ({
        cpu:    4000,   // /proc/stat diff poll interval (ms)
        ram:    5000    // /proc/meminfo poll interval (ms)
    })


    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool expanded: false

    signal closeRequested()
    signal powerAction(string action, string label)

    // ── GEOMETRY ──────────────────────────────────────────────────────────────
    // Follows the power menu's real height; the menu stays loaded while it collapses
    property real powerContainerHeight: expanded && powerLoader.item ? powerLoader.item.implicitHeight : 0
    implicitHeight: 52 + powerContainerHeight
    Behavior on powerContainerHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header row: pfp | username | [power btn / chips]
        RowLayout {
            Layout.fillWidth:       true
            Layout.preferredHeight: 52
            spacing: 12

            // Circular profile picture (masked with OpacityMask)
            Item {
                width:            48
                height:           48
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    id:           pfpMask
                    anchors.fill: parent
                    radius:       width / 2
                    visible:      false
                }
                Item {
                    anchors.fill:  parent
                    layer.enabled: root.visible
                    layer.smooth:  true
                    layer.effect:  OpacityMask { maskSource: pfpMask }

                    Image {
                        anchors.fill: parent
                        fillMode:     Image.PreserveAspectCrop
                        source:       Svc.AvatarState.avatarUrl
                        mipmap:       true
                        smooth:       true
                        cache:        true
                        asynchronous: true
                        sourceSize:   Qt.size(256, 256)
                    }
                }

                // Circular border overlay
                Rectangle {
                    anchors.fill:  parent
                    radius:        width / 2
                    color:         "transparent"
                    border.width:  1
                    border.color:  Theme.outline
                    antialiasing:  true
                }
            }

            // Username
            Text {
                text:              root.profileName
                font.family:       Theme.textFont
                font.pixelSize:    20
                font.weight:       700
                color:             Theme.fgMain
                Layout.fillWidth:  true
                verticalAlignment: Text.AlignVCenter
                elide:             Text.ElideRight
            }

            // Right cluster: power button above, CPU+RAM chips below
            ColumnLayout {
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                spacing: 5

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: 8

                    Rectangle {
                        id:     pwrBtn
                        width:  24
                        height: 24
                        radius: 12
                        color:  pwrTap.pressed || pwrHover.hovered || root.expanded ? Theme.accentRed : Theme.subtleFill
                        border.width: 1
                        border.color: root.expanded ? Theme.accentRed : Theme.outline
                        scale:  pwrTap.pressed ? 0.95 : 1.0

                        Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation  { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            topPadding:   1
                            rightPadding: -1
                            text:           "󰐥"
                            font.family:    Theme.iconFont
                            font.pixelSize: 14
                            color: (pwrHover.hovered || root.expanded || pwrTap.pressed) ? Theme.fgOnAccent : Theme.accentRed
                        }

                        HoverHandler { id: pwrHover }
                        TapHandler   { id: pwrTap; onTapped: root.expanded = !root.expanded }
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: 6
                    Lib.Chip { icon: "󰻠"; text: cpu.value ?? "0%" }
                    Lib.Chip { icon: "󰍛"; text: ram.value ?? "0%" }
                }
            }
        }

        // Power menu container — collapses to 0 height when closed
        Item {
            id:                     powerContainer
            Layout.fillWidth:       true
            Layout.preferredHeight: root.powerContainerHeight
            height:                 root.powerContainerHeight
            clip:                   true

            Loader {
                id:     powerLoader
                active: root.expanded || root.powerContainerHeight > 0
                anchors { left: parent.left; right: parent.right; top: parent.top }
                sourceComponent: Component {
                    PowerMenuGrid {
                        onCloseRequested:  root.expanded = false
                        onActionRequested: function(act, lbl) { root.powerAction(act, lbl) }
                    }
                }
            }
        }
    }

    // ── CPU POLLER ────────────────────────────────────────────────────────────
    // Computes usage from the delta between two consecutive /proc/stat reads.
    Svc.CommandPoll {
        id:       cpu
        running:  root.active && root.visible
        interval: root.intervals.cpu
        command:  root.cmds.cpu
        property var prevIdle:  0
        property var prevTotal: 0
        parse: function(out) {
            const parts     = String(out).split(/\s+/)
            const idle      = Number(parts[4]) + Number(parts[5])   // idle + iowait
            const total     = parts.slice(1).reduce((s, v) => s + Number(v), 0)
            const diffTotal = total - prevTotal
            const usage     = diffTotal > 0 ? (1 - (idle - prevIdle) / diffTotal) * 100 : 0
            prevIdle  = idle
            prevTotal = total
            return Math.round(usage) + "%"
        }
    }

    // ── RAM POLLER ────────────────────────────────────────────────────────────
    Svc.CommandPoll {
        id:       ram
        running:  root.active && root.visible
        interval: root.intervals.ram
        command:  root.cmds.ram
        parse:    function(out) { return String(out).trim() }
    }
}
