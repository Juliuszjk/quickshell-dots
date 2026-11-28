import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Svc
import "../../../../components" as Lib
import "../../../../utils"

// SatelliteRail — the running timers the big ring isn't showing, as mini rings
// (time left inside, name under it) in a rail right of the ring panel, behind
// a thin divider. Click shows one in the big ring, middle click pauses it.
// Columns are added once a column runs out of the panel's height. Reads
// `view`'s helpers (TimerView).

RowLayout {
    id: root

    required property var view
    property real maxHeight: 176     // the panel's inner height: rows that fit in it
    readonly property int cellH: 44 + 3 + 14 + 4   // ring, gap, name line, padding

    readonly property var others: view.timers.filter(t => !view.shown || t.id !== view.shown.id)

    spacing: 14

    Lib.Separator { vertical: true }

    Grid {
        id: grid
        Layout.alignment: Qt.AlignVCenter
        flow:          Grid.TopToBottom
        rowSpacing:    10
        columnSpacing: 6
        rows: Math.max(1, Math.floor((root.maxHeight + rowSpacing) / (root.cellH + rowSpacing)))

        Repeater {
            model: root.others
            delegate: Satellite { view: root.view; cellH: root.cellH }
        }
    }

    // One timer: a 44 px ring with its time inside, the name under it
    component Satellite: Rectangle {
        id: sat
        property var view
        required property var modelData
        readonly property var t: modelData
        readonly property color tint: t.done ? Theme.accent
                                     : t.paused ? Theme.fgMuted
                                     : sat.view.last10(t) ? Theme.accentRed : Theme.accent
        property int cellH

        implicitWidth:  Math.max(44, nameText.width) + 8
        implicitHeight: cellH
        radius: Theme.radiusInner
        color:  satMouse.containsMouse ? Theme.subtleFillHover : "transparent"
        Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutQuad } }

        TimerRing {
            id: mini
            anchors { top: parent.top; topMargin: 2; horizontalCenter: parent.horizontalCenter }
            size:      44
            thickness: 4
            steps:     sat.t.steps
            step:      sat.t.step
            frac:      sat.view.frac(sat.t)
            tint:      sat.tint

            Text {
                id: miniDigits
                anchors.centerIn: parent
                text: sat.t.done ? "󰂞" : Svc.Timers.fmt(sat.view.remSec(sat.t))
                font.family:    sat.t.done ? Theme.iconFont : Theme.textFont
                // 11 px fits m:ss; h:mm:ss shrinks to the ring's inner 36 px less a margin
                font.pixelSize: sat.t.done ? 16 : Math.max(7, Math.min(11, Math.floor(11 * 31 / Math.max(1, miniMetrics.advanceWidth))))
                font.weight:    Font.DemiBold
                font.features:  { "tnum": 1 }
                TextMetrics {
                    id: miniMetrics
                    text:           miniDigits.text
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                    font.weight:    Font.DemiBold
                    font.features:  { "tnum": 1 }
                }
                color: sat.t.done || sat.t.paused || sat.view.last10(sat.t) ? sat.tint : Theme.fgMain
            }
        }
        Text {
            id: nameText
            anchors { top: mini.bottom; topMargin: 3; horizontalCenter: parent.horizontalCenter }
            width:          Math.min(implicitWidth, 64)
            horizontalAlignment: Text.AlignHCenter
            elide:          Text.ElideRight
            text:           sat.view.title(sat.t)
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          Theme.fgMuted
        }

        MouseArea {
            id: satMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            // Middle click pauses / resumes, like the bar
            onClicked: (m) => {
                if (m.button === Qt.MiddleButton && !sat.t.done) Svc.Timers.toggle(sat.t.id)
                else sat.view.select(sat.t.id)
            }
        }
    }
}
