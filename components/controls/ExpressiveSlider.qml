import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../../theme.js" as Theme

// ExpressiveSlider — full-width pill slider with an icon, fill glow, and squish feedback.
// The icon colour flips from fgMuted to fgOnAccent once the fill passes `thresholds.iconColorFlip`.
// `userChanged` is emitted at most every `timing.throttle` ms to avoid flooding backends.
// The handle is invisible — the entire pill is the interactive surface.

Item {
    id: root


    // ── STATE & PROPERTIES ────────────────────────────────────────────────────
    implicitHeight:   32
    Layout.fillWidth: true

    property string icon:        ""
    property real   from:        0
    property real   to:          100
    property alias  value:       slider.value
    property bool   pressed:     slider.pressed
    property color  accentColor: Theme.accent

    signal userChanged(real v)

    // ── THROTTLE TIMER ────────────────────────────────────────────────────────
    // Coalesces rapid drag events before forwarding to backend
    Timer {
        id:       send
        interval: 70
        repeat:   false
        onTriggered: root.userChanged(slider.value)
    }

    // ── SLIDER ────────────────────────────────────────────────────────────────
    Slider {
        id:           slider
        anchors.fill: parent
        from:         root.from
        to:           root.to
        hoverEnabled: true

        onMoved:          send.restart()
        onPressedChanged: if (!pressed) send.restart()

        background: Rectangle {
            x:      slider.leftPadding
            y:      (slider.availableHeight - height) / 2
            width:  slider.availableWidth
            height: 32
            radius: 16
            color:  Theme.bgItem

            // Press squish — wider & shorter on press
            transform: Scale {
                origin.x: parent.width  / 2
                origin.y: parent.height / 2
                xScale: slider.pressed ? 1.02 : 1.0
                yScale: slider.pressed ? 0.95 : 1.0
                Behavior on xScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                Behavior on yScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
            }

            // Accent fill — opacity scales with position for a glow feel
            Rectangle {
                width:  slider.visualPosition * parent.width
                height: parent.height
                radius: 16
                color:  root.accentColor
                opacity: 0.2 + (slider.visualPosition * 0.6)
                Behavior on width   { NumberAnimation { duration: 80 } }
                Behavior on opacity { NumberAnimation { duration: 150  } }
            }

            // Icon
            Item {
                anchors.left:           parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin:     18
                width:  18
                height: 18

                Text {
                    anchors.centerIn: parent
                    text:             root.icon
                    font.family:      Theme.iconFont
                    font.pixelSize:   16
                    // Flip to white once fill covers enough of the pill
                    color:            slider.visualPosition > 0.15 ? Theme.fgOnAccent : Theme.fgMuted
                    
                    Behavior on color { ColorAnimation { duration: 200 } }
                    // Pop on hover/press
                    transformOrigin: Item.Center
                    scale:           slider.hovered || slider.pressed ? 1.3 : 1.0
                    Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                }
            }
        }

        // Invisible handle — pill surface is the whole control
        handle: Item { width: 0; height: 0 }
    }
}
