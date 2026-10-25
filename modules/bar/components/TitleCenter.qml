import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell.Hyprland
import "../../../theme.js" as Theme
import "../../../services" as Svc

// TitleCenter — middle of the bar: the playing track (any MPRIS player that is
// playing) or, otherwise, the focused window's title, in a pill (merged bar
// styles: in BarBackground's title tab, which takes this item's bounds). While a
// track plays, a ring around the note shows its progress and three bars bounce
// next to it; both step (position every 500 ms, bars 8 times a second) instead
// of animating smoothly, so the bar isn't redrawn every frame for a whole song.
// Both pause under the lock screen.

Item {
    id: centerGroup

    readonly property color textColor: Svc.TitleState.useAccentColor ? Theme.accent : Theme.fgMain

    height: 34

    // Whatever MPRIS player is playing right now
    property var    player:      Svc.Media.playing
    property bool   isPlaying:   player !== null
    property string trackTitle:  player ? player.trackTitle  : ""
    property string trackArtist: player ? player.trackArtist : ""

    width: (isPlaying ? mediaRow.implicitWidth : Math.min(titleText.implicitWidth, 500)) + 32

    // ── PROGRESS ──────────────────────────────────────────────────────────────
    readonly property bool tracking: isPlaying && visible && !Svc.LockState.locked
    readonly property real progress: player && player.length > 0 ? Math.min(1, player.position / player.length) : 0

    property bool _polling: false
    function poll(on) {
        if (on === _polling) return
        _polling = on
        on ? Svc.Media.acquirePosition() : Svc.Media.releasePosition()
    }
    onTrackingChanged: poll(tracking)
    Component.onCompleted: poll(tracking)
    Component.onDestruction: poll(false)

    property var eq: [0.3, 0.3, 0.3]
    Timer {
        interval: 125
        repeat:   true
        running:  centerGroup.tracking
        onTriggered: centerGroup.eq = [Math.random(), Math.random(), Math.random()]
        onRunningChanged: if (!running) centerGroup.eq = [0.3, 0.3, 0.3]
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color:  Svc.BarStyle.pillBg
    }

    // Active window title
    Text {
        id: titleText
        anchors.centerIn: parent
        visible:        !parent.isPlaying
        text:           Hyprland.activeToplevel?.title ?? "Desktop"
        font.family:    Theme.textFont
        font.weight:    Font.DemiBold
        font.pixelSize: 15
        color:          centerGroup.textColor
        width:          Math.min(implicitWidth, 500)
        elide:          Text.ElideRight
    }

    // Media player row
    RowLayout {
        id: mediaRow
        anchors.centerIn: parent
        visible:  parent.isPlaying
        spacing:  10

        Item {
            Layout.preferredWidth:  22
            Layout.preferredHeight: 22

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor:   "transparent"
                    strokeColor: Qt.alpha(Theme.fgMain, 0.15)
                    strokeWidth: 2
                    PathAngleArc { centerX: 11; centerY: 11; radiusX: 10; radiusY: 10; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    fillColor:   "transparent"
                    strokeColor: Theme.accent
                    strokeWidth: 2
                    capStyle:    ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 11; centerY: 11; radiusX: 10; radiusY: 10
                        startAngle: -90
                        sweepAngle: 360 * Math.max(0.005, centerGroup.progress)
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                text:           "󰎇"
                font.family:    Theme.iconFont
                font.pixelSize: 11
                color:          Theme.accent
            }
        }

        Text {
            text:           centerGroup.trackTitle + " - " + centerGroup.trackArtist
            textFormat:     Text.StyledText
            font.family:    Theme.textFont
            font.weight:    Font.DemiBold
            font.pixelSize: 15
            color:          centerGroup.textColor
            Layout.maximumWidth: 350
            elide:          Text.ElideRight
        }

        // Equalizer
        Row {
            Layout.preferredHeight: 13
            Layout.alignment:       Qt.AlignVCenter
            spacing: 2

            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    anchors.bottom: parent.bottom
                    width:  3
                    height: 4 + 9 * centerGroup.eq[index]
                    radius: 1.5
                    color:  Theme.accent
                }
            }
        }
    }
}
