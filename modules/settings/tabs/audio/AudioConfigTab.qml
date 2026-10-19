import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../../../theme.js" as Theme

// ── AudioConfigTab ─────────────────────────────────────────────────────────
// Card profile selector — each card is a collapsible dropdown.
Item {
    id: root
    required property var ctx

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int animDurationMs: 180

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var  cardPorts: []
    property bool loading:   true
    // Only one card open at a time; -1 = all closed
    property int  openIndex: -1

    // ── CONNECTIONS ───────────────────────────────────────────────────────────
    Process {
        id: procCards
        command: ["bash", "-c", "pactl -f json list cards 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const cards = JSON.parse(String(text || "").trim() || "[]")
                    root.cardPorts = cards.map(function(c) {
                        return {
                            cardName:      c.name,
                            cardDesc:      (c.properties && c.properties["device.description"]) || c.name,
                            activeProfile: c["active_profile"] || "",
                            profiles: Object.keys(c.profiles || {}).map(function(k) {
                                return {
                                    name:      k,
                                    desc:      (c.profiles[k] && c.profiles[k].description) || k,
                                    available: (c.profiles[k] && c.profiles[k].available) !== false
                                }
                            })
                        }
                    })
                } catch(e) {
                    root.cardPorts = []
                }
                root.loading = false
            }
        }
    }

    Process { id: procSet; running: false }

    Timer {
        interval: 300; running: true; repeat: false
        onTriggered: procCards.running = true
    }

    Timer {
        id: reloadTimer; interval: 900; repeat: false
        onTriggered: { root.loading = true; if (!procCards.running) procCards.running = true }
    }

    function setProfile(cardName, profile) {
        procSet.command = ["bash", "-c", "pactl set-card-profile " + cardName + " " + profile]
        procSet.running = true
        reloadTimer.restart()
    }

    // ── UI ────────────────────────────────────────────────────────────────────
    Text {
        anchors.centerIn: parent
        visible: root.loading
        text: "Loading…"
        color: Theme.fgMuted
        font.family: Theme.textFont
        font.pixelSize: 14
    }

    ScrollView {
        anchors.fill: parent
        clip: true
        visible: !root.loading
        ScrollBar.vertical.policy: ScrollBar.AsNeeded

        // Column (not ColumnLayout) — children size themselves, no stretch fighting
        Column {
            width: root.width
            spacing: 8

            Repeater {
                model: root.cardPorts

                // Each delegate is a Column: header + animated profile list
                Column {
                    required property var modelData
                    required property int index
                    id: cardCol

                    width: parent.width
                    spacing: 0

                    readonly property bool isOpen: root.openIndex === cardCol.index

                    // ── Header ────────────────────────────────────────────────
                    Rectangle {
                        id: headerRect
                        width: cardCol.width
                        height: 48
                        radius: 10
                        color: headerHover.containsMouse
                               ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.08)
                               : Theme.bgCard
                        border.width: 1
                        border.color: cardCol.isOpen
                                      ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.35)
                                      : Theme.outline
                        Behavior on color      { ColorAnimation { duration: 100 } }
                        Behavior on border.color { ColorAnimation { duration: 100 } }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                            spacing: 10

                            Text {
                                text: {
                                    const n = (cardCol.modelData.cardName || "").toLowerCase()
                                    if (n.includes("bluez"))  return "󰋋"
                                    if (n.includes("hdmi") || n.includes("nvidia")) return "󰍹"
                                    return "󰓃"
                                }
                                font.family: Theme.iconFont
                                font.pixelSize: 18
                                color: Theme.accent
                            }

                            Text {
                                text: cardCol.modelData.cardDesc
                                color: Theme.fgMain
                                font.family: Theme.textFont
                                font.pixelSize: 14
                                font.bold: true
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            // Active profile preview when closed
                            Text {
                                visible: !cardCol.isOpen
                                text: {
                                    const p = cardCol.modelData.profiles.find(
                                        function(x) { return x.name === cardCol.modelData.activeProfile })
                                    return p ? p.desc : ""
                                }
                                color: Theme.fgMuted
                                font.family: Theme.textFont
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                Layout.maximumWidth: 220
                            }

                            // Chevron
                            Text {
                                text: cardCol.isOpen ? "󰅃" : "󰅀"
                                font.family: Theme.iconFont
                                font.pixelSize: 16
                                color: Theme.fgMuted
                            }
                        }

                        MouseArea {
                            id: headerHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openIndex = cardCol.isOpen ? -1 : cardCol.index
                        }
                    }

                    // ── Profile list (animated clip container) ────────────────
                    Item {
                        id: profilesClip
                        width: cardCol.width
                        // Target height: full content when open, 0 when closed
                        height: cardCol.isOpen ? profilesInner.implicitHeight : 0
                        clip: true
                        Behavior on height {
                            NumberAnimation { duration: root.animDurationMs; easing.type: Easing.OutCubic }
                        }

                        // Border that merges with header (overlap by 1px to hide gap)
                        Rectangle {
                            width: parent.width
                            height: parent.height + 10  // extra so bottom radius is hidden when animating
                            y: -1
                            radius: 10
                            color: Theme.bgCard
                            border.width: 1
                            border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.35)
                        }

                        Column {
                            id: profilesInner
                            width: parent.width
                            padding: 6
                            spacing: 4

                            Repeater {
                                model: cardCol.modelData.profiles

                                Rectangle {
                                    required property var modelData
                                    id: profileRow

                                    readonly property bool active:
                                        modelData.name === cardCol.modelData.activeProfile

                                    width: profilesInner.width - 12
                                    x: 6
                                    height: 38
                                    radius: 8
                                    color: active
                                           ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                                           : (rowHover.containsMouse && modelData.available
                                              ? Qt.rgba(Theme.fgMain.r, Theme.fgMain.g, Theme.fgMain.b, 0.07)
                                              : "transparent")
                                    border.width: active ? 1 : 0
                                    border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.4)
                                    opacity: modelData.available ? 1.0 : 0.4
                                    Behavior on color { ColorAnimation { duration: 80 } }

                                    Row {
                                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                        spacing: 10

                                        Rectangle {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 7; height: 7; radius: 4
                                            color: active ? Theme.accent : "transparent"
                                            border.width: 1
                                            border.color: active ? Theme.accent : Theme.fgMuted
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: profileRow.width - 12 - 7 - 10 - (active ? 50 : 0) - 24
                                            text: profileRow.modelData.desc
                                            color: active ? Theme.accent : Theme.fgMain
                                            font.family: Theme.textFont
                                            font.pixelSize: 13
                                            font.bold: active
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: active
                                            text: "Active"
                                            color: Theme.accent
                                            font.family: Theme.textFont
                                            font.pixelSize: 11
                                            font.bold: true
                                            opacity: 0.75
                                        }
                                    }

                                    MouseArea {
                                        id: rowHover
                                        anchors.fill: parent
                                        hoverEnabled: profileRow.modelData.available
                                        enabled: profileRow.modelData.available && !profileRow.active
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: root.setProfile(
                                            cardCol.modelData.cardName,
                                            profileRow.modelData.name)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item { width: 1; height: 12 }
        }
    }
}
