import QtQuick
import ".."
import "../../../theme.js" as Theme

// ClassChip — the class going on now (USOS plan) in the bar's title tab
// (TitleCenter): a 22 px ring of the time gone, the minutes left and the class
// name. Over the last 30 min the ring and the minutes shift from the accent to
// red. The owner passes `cls` and `nowMs` (ticking once a minute), so nothing
// here runs a timer.

Item {
    id: root

    property var   cls:   null      // a Svc.UsosService class: { title, start, end, … }
    property real  nowMs: Date.now()
    property color textColor: Theme.fgMain

    readonly property real total:   cls ? Math.max(1, cls.end - cls.start) : 1
    readonly property int  minLeft: cls ? Math.max(0, Math.ceil((cls.end - nowMs) / 60000)) : 0
    readonly property real gone:    cls ? Math.min(1, Math.max(0, (nowMs - cls.start) / total)) : 0
    readonly property real warmth:  Math.min(1, Math.max(0, 1 - minLeft / 30))
    readonly property color stateColor: Qt.tint(Theme.accent, Qt.alpha(Theme.accentRed, warmth))

    implicitWidth:  row.implicitWidth
    implicitHeight: 22

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        // ── RING ──────────────────────────────────────────────────────────────
        BarRing {
            anchors.verticalCenter: parent.verticalCenter
            value: root.gone
            color: root.stateColor
            icon:  "󰑴"
        }

        // ── TIME LEFT AND NAME ────────────────────────────────────────────────
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           root.minLeft + " min"
            font.family:    Theme.textFont
            font.weight:    Font.DemiBold
            font.pixelSize: 15
            font.features:  { "tnum": 1 }
            color:          root.warmth > 0 ? root.stateColor : root.textColor
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           root.cls ? root.cls.title : ""
            elide:          Text.ElideRight
            width:          Math.min(implicitWidth, 260)
            font.family:    Theme.textFont
            font.weight:    Font.Medium
            font.pixelSize: 13
            color:          Theme.fgMuted
        }
    }
}
