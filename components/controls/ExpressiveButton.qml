import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects
import "../../theme.js" as Theme

// ExpressiveButton — icon + label tile used in the Hub quick-action grid.
// Active state fills the background with Theme.accent.
// Hover triggers an icon pop-scale and a subtle overlay tint.
// Press squishes the tile (xScale > 1, yScale < 1) for tactile feedback.
// Set hasCustomColor: true + customIconColor to override the icon tint.
// progress (0–1) draws a ring around the icon, e.g. a battery level; -1 hides it.

Item {
    id: root


    // ── STATE & PROPERTIES ────────────────────────────────────────────────────
    implicitHeight:   Theme.btnH
    Layout.fillWidth: true

    property string icon:            ""
    property string label:           ""
    property bool   active:          false
    property int    fixX:            0          // pixel nudge applied to icon for alignment quirks
    property color  customIconColor: "transparent"
    property bool   hasCustomColor:  false
    property real   progress:        -1

    signal clicked()
    signal rightClicked()

    // ── PRESS SQUISH ──────────────────────────────────────────────────────────
    transform: Scale {
        origin.x: root.width  / 2
        origin.y: root.height / 2
        xScale: mouse.pressed ? 1.03 : 1.0
        yScale: mouse.pressed ? 0.96 : 1.0
        Behavior on xScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
        Behavior on yScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
    }

    // ── BACKGROUND ────────────────────────────────────────────────────────────
    Rectangle {
        id:           bg
        anchors.fill: parent
        radius:       Theme.radiusInner
        color:        root.active ? Theme.accent : Theme.bgItem
        Behavior on color { ColorAnimation { duration: 200 } }

        // Hover overlay — black tint when active, white tint when inactive
        Rectangle {
            anchors.fill: parent
            radius:       parent.radius
            color:        root.active ? "black" : "white"
            opacity:      mouse.containsMouse ? (root.active ? 0.10 : 0.08) : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }

        // ── CONTENT ───────────────────────────────────────────────────────────
        ColumnLayout {
            anchors.centerIn: parent
            spacing:          0

            // Icon
            Item {
                Layout.alignment:  Qt.AlignHCenter
                Layout.topMargin:  2
                Layout.leftMargin: root.fixX > 0 ? root.fixX : 0
                Layout.rightMargin:root.fixX < 0 ? -root.fixX : 0
                width:  24
                height: 24

                // Progress ring, drawn just outside the 24 px icon box
                Shape {
                    id:               ring
                    anchors.centerIn: parent
                    width:  30; height: 30
                    visible:          root.progress >= 0
                    preferredRendererType: Shape.CurveRenderer

                    readonly property color tint: root.active ? Theme.fgOnAccent : Theme.fgMain

                    ShapePath {
                        strokeColor: Qt.alpha(ring.tint, 0.25)
                        strokeWidth: 2.5
                        fillColor:   "transparent"
                        PathAngleArc { centerX: 15; centerY: 15; radiusX: 13.5; radiusY: 13.5; startAngle: 0; sweepAngle: 360 }
                    }
                    ShapePath {
                        strokeColor: ring.tint
                        strokeWidth: 2.5
                        fillColor:   "transparent"
                        capStyle:    ShapePath.RoundCap
                        PathAngleArc {
                            centerX: 15; centerY: 15; radiusX: 13.5; radiusY: 13.5
                            startAngle: -90
                            sweepAngle: 360 * Math.max(0, Math.min(1, root.progress))
                            Behavior on sweepAngle { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text:             root.icon
                    font.family:      Theme.iconFont
                    font.pixelSize:   root.progress >= 0 ? 15 : 20
                    color:            root.active ? Theme.fgOnAccent 
                                                  : (root.hasCustomColor ? root.customIconColor : Theme.fgMain)
                    
                    // Icon pop on hover
                    transformOrigin: Item.Center
                    scale: mouse.containsMouse ? 1.20 : 1.0
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                }
            }

            // Label
            Text {
                text:              root.label
                font.family:       Theme.textFont
                font.pixelSize:    13
                font.weight:       500
                color:             root.active ? Theme.fgOnAccent : Theme.fgMain
                opacity:           root.active ? 0.9 : 0.7
                Layout.alignment:  Qt.AlignHCenter
                Layout.maximumWidth: root.width - 8
                elide:             Text.ElideRight
            }
        }
    }

    // ── INPUT ─────────────────────────────────────────────────────────────────
    MouseArea {
        id:              mouse
        anchors.fill:    parent
        hoverEnabled:    true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (m) => m.button === Qt.RightButton ? root.rightClicked() : root.clicked()
    }
}
