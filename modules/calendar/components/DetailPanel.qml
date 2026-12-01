import QtQuick
import QtQuick.Layouts
import "./controls" as Controls
import "../editor"
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../utils"

// DetailPanel — the window's right side panel, slid in over the body: a class
// (read-only, from USOS), an own event with Edit / Delete, or the event editor.

Item {
    id: root

    required property var menu
    readonly property alias editor: editor

    readonly property bool open: menu.editing || menu.selectedItem !== null
    readonly property var  item: menu.selectedItem
    readonly property bool own:  item !== null && item.kind === "own"
    readonly property color tint: item ? menu.colorOf(item) : Theme.fgMuted

    width: 310
    visible: open || slide.x < width + 20
    clip: false

    // ── FACT ROW ──────────────────────────────────────────────────────────────
    component Fact: RowLayout {
        id: fact
        property string glyph: ""
        property string main:  ""
        property string small: ""

        Layout.fillWidth: true
        visible: main !== ""
        spacing: 6

        Text {
            Layout.preferredWidth: 26
            Layout.alignment:      Qt.AlignTop
            horizontalAlignment:   Text.AlignHCenter
            text:           fact.glyph
            font.family:    Theme.iconFont
            font.pixelSize: 15
            color:          Theme.fgMuted
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text:           fact.main
                wrapMode:       Text.Wrap
                font.family:    Theme.textFont
                font.pixelSize: 13
                color:          Theme.fgMain
            }
            Text {
                Layout.fillWidth: true
                visible:        fact.small !== ""
                text:           fact.small
                wrapMode:       Text.Wrap
                font.family:    Theme.textFont
                font.pixelSize: 11
                color:          Theme.fgMuted
            }
        }
    }

    // Off to the right when closed; the body's clip hides it there
    Item {
        id: slide
        width:  parent.width
        height: parent.height
        x:      root.open ? 0 : root.width + 20
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        // ── DETAILS ───────────────────────────────────────────────────────────
        Rectangle {
            anchors.fill: parent
            visible:      !root.menu.editing && root.item !== null
            radius:       Theme.radiusInner
            color:        Theme.bgCard
            border.width: 1
            border.color: Theme.border

            // Swallow clicks so they don't reach the body below
            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors { fill: parent; margins: 16 }
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    TypeChip {
                        label:   root.item ? (root.own ? "Event" : root.item.typeLabel) : ""
                        tint:    root.tint
                        neutral: root.own
                    }
                    TypeChip {
                        visible: root.item !== null && root.menu.isNow(root.item)
                        label:   "Now"
                        tint:    Theme.accent
                    }
                    Item { Layout.fillWidth: true }
                    Controls.NavBtn { icon: "󰅖"; onClicked: root.menu.closePanel() }
                }

                Text {
                    Layout.fillWidth: true
                    text:           root.item ? root.item.title : ""
                    wrapMode:       Text.Wrap
                    font.family:    Theme.textFont
                    font.pixelSize: 18
                    font.weight:    700
                    color:          Theme.fgMain
                }

                Text {
                    Layout.fillWidth: true
                    textFormat: Text.StyledText
                    wrapMode:   Text.Wrap
                    text: {
                        const it = root.item
                        if (!it) return ""
                        const day = Qt.locale("en_GB").toString(Dates.parseDateStr(it.date), "ddd d MMM")
                        if (it.allDay) return day + " · all day"
                        return day + " · " + Dates.shortTime(it.startTime) + "–" + Dates.shortTime(it.endTime)
                            + " <font color=\"" + Theme.fgMuted + "\">(" + Dates.durationLabel(it.e - it.s) + ")</font>"
                    }
                    font.family:    Theme.textFont
                    font.pixelSize: 13
                    color:          Theme.fgMain
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    visible: root.item !== null && !root.own

                    Fact {
                        glyph: "󰍎"
                        main:  root.item && root.item.room ? "Room " + root.item.room : ""
                        small: root.item ? root.item.building || "" : ""
                    }
                    Fact {
                        glyph: "󰀄"
                        main:  root.item ? root.item.lecturer || "" : ""
                    }
                    Fact {
                        glyph: "󰓹"
                        main:  root.item ? root.item.typeLabel || "" : ""
                        small: root.item && root.item.group ? "Group " + root.item.group : ""
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    visible: root.own

                    Fact {
                        glyph: "󰍎"
                        main:  root.own ? root.item.location || "" : ""
                    }
                    Fact {
                        glyph: "󰃭"
                        main:  root.own ? root.item.calendar || "Google Calendar" : ""
                        small: root.own && root.item.calendar ? "Google Calendar" : ""
                    }
                    Fact {
                        glyph: "󰦨"
                        main:  root.own ? root.item.description || "" : ""
                    }
                }

                Item { Layout.fillHeight: true }

                // ── FOOT ──────────────────────────────────────────────────────
                Rectangle {
                    Layout.fillWidth:       true
                    Layout.preferredHeight: roRow.implicitHeight + 20
                    visible: root.item !== null && !root.own
                    radius:  12
                    color:   Theme.subtleFill

                    RowLayout {
                        id: roRow
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 6
                        Text {
                            text:           "󰌾"
                            font.family:    Theme.iconFont
                            font.pixelSize: 13
                            color:          Theme.fgMuted
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "From USOS · read-only" + (Svc.UsosService.stale ? " · saved copy" : "")
                            elide:          Text.ElideRight
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            color:          Theme.fgMuted
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.own && root.item.evt.writable !== false
                    spacing: 8

                    Controls.PillBtn {
                        Layout.fillWidth: true
                        icon:  "󰏫"
                        label: "Edit"
                        onClicked: root.menu.editEvent(root.item.evt)
                    }
                    Controls.PillBtn {
                        Layout.fillWidth: true
                        icon:  "󰆴"
                        label: "Delete"
                        tint:  Theme.accentRed
                        onClicked: root.menu.deleteEvent(root.item.evt)
                    }
                }
            }
        }

        // ── EDITOR ────────────────────────────────────────────────────────────
        EventEditor {
            id: editor
            anchors.fill: parent
            visible: root.menu.editing
            availableCalendars: Svc.CalendarService.writableCalendars
            onAccepted: function(title, startDt, endDt, loc, desc, cal) {
                root.menu.saveEvent(title, startDt, endDt, loc, desc, cal)
            }
            onCancelled: root.menu.closePanel()
        }
    }
}
