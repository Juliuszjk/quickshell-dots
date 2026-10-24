pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import ".."
import "../../../services" as Svc
import "../../../theme.js" as Theme

// BarStyleMenu — the clock's dropdown: picks the bar style (Svc.BarStyle), each
// row with a tiny preview of the screen's top edge. Stays open after a pick, so
// the styles can be flipped through.

BarDropdownMenu {
    id: root

    required property var barPalette
    menuBgColor: barPalette.bg
    minMenuW:    260

    // ── HEADER ────────────────────────────────────────────────────────────────
    Text {
        text: qsTr("Bar style")
        color: Theme.fgMain
        font.family: Theme.textFont
        font.pixelSize: 15
        font.bold: true
        Layout.fillWidth: true
        Layout.topMargin: 2
        Layout.leftMargin: 2
        Layout.bottomMargin: 2
    }

    // ── STYLES ────────────────────────────────────────────────────────────────
    Repeater {
        model: Svc.BarStyle.styles

        Rectangle {
            id: row
            required property var modelData
            readonly property bool selected: Svc.BarStyle.style === modelData.id

            Layout.fillWidth: true
            Layout.preferredHeight: 44
            radius: 10
            color: selected ? Qt.alpha(Theme.accent, 0.14)
                 : (rowMouse.containsMouse ? Theme.bgItemHover : "transparent")
            Behavior on color { ColorAnimation { duration: 120 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 10
                spacing: 10

                StylePreview {
                    styleId: row.modelData.id
                    fill:    row.selected ? Theme.accent : Theme.fgMuted
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: row.modelData.name
                        color: Theme.fgMain
                        font.family: Theme.textFont
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: row.modelData.hint
                        color: Theme.fgMuted
                        font.family: Theme.textFont
                        font.pixelSize: 11
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                }

                Text {
                    text: "󰄬"
                    visible: row.selected
                    color: Theme.accent
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                }
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Svc.BarStyle.set(row.modelData.id)
            }
        }
    }

    // ── PREVIEW ───────────────────────────────────────────────────────────────
    // A 44×28 sketch of the screen's top: pills, docked blocks, liquid runs or
    // the frame (overlapping pieces, winding fill)
    component StylePreview: Rectangle {
        id: preview
        property string styleId
        property color  fill

        implicitWidth:  44
        implicitHeight: 28
        radius: 5
        color:  Qt.alpha(Theme.fgMain, 0.06)
        clip:   true

        function stadium(x, y, w, h) {
            const r = h / 2
            return `M ${x + r} ${y} L ${x + w - r} ${y} A ${r} ${r} 0 0 1 ${x + w - r} ${y + h}`
                 + ` L ${x + r} ${y + h} A ${r} ${r} 0 0 1 ${x + r} ${y} Z`
        }

        readonly property string tab:    "M 16 0 L 28 0 Q 25 0 25 2.5 Q 25 5 23 5 L 21 5 Q 19 5 19 2.5 Q 19 0 16 0 Z"
        readonly property string docked: "M 0 0 L 15 0 Q 12 0 12 3 Q 12 6 9 6 L 3 6 Q 0 6 0 9 Z"
                                       + " M 44 0 L 29 0 Q 32 0 32 3 Q 32 6 35 6 L 41 6 Q 44 6 44 9 Z " + tab
        readonly property string liquid: "M 0 0 L 15 0 Q 12 0 12 3 Q 12 6 9 6 L 6 6 C 1 6 0 9 0 16 Z"
                                       + " M 44 0 L 29 0 Q 32 0 32 3 Q 32 6 35 6 L 38 6 C 43 6 44 9 44 16 Z " + tab
        readonly property string frame:  docked + " M 0 0 L 44 0 L 44 2 L 0 2 Z M 0 0 L 2 0 L 2 28 L 0 28 Z"
                                       + " M 42 0 L 44 0 L 44 28 L 42 28 Z M 0 26 L 44 26 L 44 28 L 0 28 Z"

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor:   preview.fill
                strokeColor: "transparent"
                fillRule:    ShapePath.WindingFill
                PathSvg {
                    path: preview.styleId === "docked" ? preview.docked
                        : preview.styleId === "liquid" ? preview.liquid
                        : preview.styleId === "frame"  ? preview.frame
                        : preview.stadium(3, 3, 11, 5) + " " + preview.stadium(17, 3, 10, 5)
                          + " " + preview.stadium(30, 3, 11, 5)
                }
            }
        }
    }
}
