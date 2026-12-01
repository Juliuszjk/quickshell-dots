import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../utils"

// SyncFooter — quiet sync line under the calendar window: when Google and USOS
// last updated (an outage only says the saved copy is shown, never in red),
// the class colour legend and the hard refresh button.

Rectangle {
    id: root

    required property var menu

    readonly property bool busy: Svc.CalendarService.loading || Svc.UsosService.loading

    implicitHeight: 34
    color:          "transparent"

    function _stamp(date) {
        if (!date) return ""
        const d = Dates.cellDate(date.getFullYear(), date.getMonth(), date.getDate())
        return (d === root.menu.todayStr ? "" : Svc.CalendarService.formatDateLabel(d) + " ")
            + Qt.formatTime(date, "H:mm")
    }

    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 1
        color:  Theme.outline
    }

    component Status: RowLayout {
        property string glyph: ""
        property string label: ""
        property color  tint:  Theme.fgMuted

        spacing: 6
        opacity: 0.8

        Rectangle {
            visible: parent.glyph === ""
            Layout.preferredWidth: 6; Layout.preferredHeight: 6; radius: 3
            color:   parent.tint
            opacity: 0.7
        }
        Text {
            visible:        parent.glyph !== ""
            text:           parent.glyph
            font.family:    Theme.iconFont
            font.pixelSize: 12
            color:          parent.tint
        }
        Text {
            text:           parent.label
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          parent.tint
        }
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 18; rightMargin: 12 }
        spacing: 16

        // Offline shows the saved events quietly; red is kept for real errors
        // (a failed create or delete)
        Status {
            readonly property bool offline: Svc.CalendarService.stale
            readonly property bool failed:  Svc.CalendarService.actionError !== ""
                                             || (!offline && Svc.CalendarService.errorMsg !== "")
            glyph: failed ? "󰅙" : offline ? "󰅤" : ""
            tint:  failed ? Theme.accentRed : Theme.fgMuted
            label: Svc.CalendarService.loading ? "Google · syncing…"
                 : failed ? "Google · " + Svc.CalendarService.errorMsg
                 : offline ? "Google unreachable · saved events"
                   + (Svc.CalendarService.lastRefresh ? " from " + root._stamp(Svc.CalendarService.lastRefresh) : "")
                 : Svc.CalendarService.lastRefresh ? "Google · synced " + root._stamp(Svc.CalendarService.lastRefresh)
                 : "Google · not synced"
        }

        Status {
            visible: root.menu.usosOn
            glyph:   Svc.UsosService.stale ? "󰅤" : ""
            label: Svc.UsosService.loading ? "USOS · updating…"
                 : !Svc.UsosService.lastSync ? "USOS · no saved plan"
                 : Svc.UsosService.stale
                   ? "USOS unreachable · plan from " + root._stamp(Svc.UsosService.lastSync)
                     + " (" + Dates.agoLabel(Svc.UsosService.lastSync, root.menu.nowMs) + ")"
                 : "USOS · updated " + root._stamp(Svc.UsosService.lastSync)
        }

        Item { Layout.fillWidth: true }

        Repeater {
            model: root.menu.usosOn && root.menu.showClasses
                ? [{ t: "lecture", l: "Lecture" }, { t: "classes", l: "Classes" }, { t: "lab", l: "Lab" }]
                : []

            RowLayout {
                required property var modelData
                spacing: 4
                Rectangle {
                    Layout.preferredWidth: 8; Layout.preferredHeight: 8; radius: 3
                    color: Colors.classColor(parent.modelData.t)
                }
                Text {
                    text:           parent.modelData.l
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                    color:          Theme.fgMuted
                }
            }
        }

        Rectangle {
            Layout.preferredWidth:  26
            Layout.preferredHeight: 26
            radius: 13
            color:  refreshMa.containsMouse ? Theme.subtleFillHover : "transparent"
            Behavior on color { ColorAnimation { duration: 100 } }

            Text {
                anchors.centerIn: parent
                text:           "󰑐"
                font.family:    Theme.iconFont
                font.pixelSize: 13
                color:          Theme.accent
                RotationAnimator on rotation {
                    running: root.busy
                    from: 0; to: 360; duration: 1000; loops: Animation.Infinite
                }
            }
            MouseArea {
                id: refreshMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                enabled:      !root.busy
                onClicked: {
                    Svc.CalendarService.hardRefresh()
                    if (root.menu.usosOn) Svc.UsosService.refresh()
                }
            }
        }
    }
}
