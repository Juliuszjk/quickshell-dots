import QtQuick
import "../../../theme.js" as Theme
import "../../../utils"
import "../../../components/controls"

// OsdPill — the volume / brightness OSD as one pill shaped like the toasts: an
// icon badge (click mutes the output), the slider, the value and, past a
// divider, the mic mute (volume) or the Night Light mode (brightness) button.

Rectangle {
    id: root

    required property string activeType
    required property int    volume
    required property bool   muted
    required property bool   isHeadphones
    required property int    briPercent
    required property bool   micMuted
    required property int    nightMode
    required property color  sliderColor
    required property var    sizing
    required property var    limits
    required property var    icons
    required property var    volumeIconFn
    required property var    brightnessIconFn

    signal toggleMute()
    signal setVolume(int value)
    signal setBrightness(int value)
    signal toggleMic()
    signal toggleNight()
    signal dragStarted()
    signal dragEnded()

    readonly property bool hovered:  pillHover.hovered
    HoverHandler { id: pillHover }

    readonly property bool isVolume: activeType === "volume"
    readonly property bool off:      isVolume && muted

    implicitWidth:  row.implicitWidth + 2 * sizing.padH
    implicitHeight: sizing.pillH
    radius:         height / 2
    color:          Colors.bg
    border.width:   1
    border.color:   Theme.border

    // Pops the badge icon on every change, like the toast's icon swap
    property real iconScale: 1
    SequentialAnimation {
        id: pop
        NumberAnimation { target: root; property: "iconScale"; to: 1.22; duration: 80; easing.type: Easing.OutQuad }
        SpringAnimation { target: root; property: "iconScale"; to: 1; spring: 5; damping: 0.3; epsilon: 0.002 }
    }
    onVolumeChanged:     if (isVolume) pop.restart()
    onMutedChanged:      if (isVolume) pop.restart()
    onBriPercentChanged: if (!isVolume) pop.restart()

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x:       root.sizing.padH
        spacing: root.sizing.gap

        // ── ICON BADGE ────────────────────────────────────────────────────────
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width:  root.sizing.badge
            height: width
            radius: width / 2
            color:  root.off ? Theme.subtleFillHover : Qt.alpha(Theme.accent, 0.18)
            Behavior on color { ColorAnimation { duration: 150 } }

            Text {
                anchors.centerIn: parent
                scale:          root.iconScale
                text:           !root.isVolume ? root.brightnessIconFn(root.briPercent)
                              : root.isHeadphones && !root.muted ? root.icons.hp
                              : root.volumeIconFn(root.volume, root.muted)
                font.family:    Theme.iconFont
                font.pixelSize: root.sizing.iconSize
                color:          root.off ? Theme.fgMuted : root.sliderColor
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            HoverHandler { enabled: root.isVolume; cursorShape: Qt.PointingHandCursor }
            TapHandler   { enabled: root.isVolume; onTapped: root.toggleMute() }
        }

        // ── SLIDER ────────────────────────────────────────────────────────────
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width:  root.sizing.trackW
            height: slider.implicitHeight

            TrackSlider {
                id: slider
                anchors.fill: parent
                value:      root.isVolume ? root.volume : root.briPercent
                from:       root.isVolume ? 0 : root.limits.briMin
                to:         root.isVolume ? root.limits.volMax : root.limits.briMax
                wheelStep:  5
                fillColor:  root.sliderColor
                trackColor: Theme.subtleFillHover
                opacity:    root.off ? 0.35 : 1.0
                trackHeight:       root.sizing.trackH
                trackHeightActive: root.sizing.trackHActive
                thumbSize:         root.sizing.thumb
                thumbSizeActive:   root.sizing.thumbActive
                dotSize:           root.sizing.thumbDot
                Behavior on opacity { NumberAnimation { duration: 200 } }

                onMoved: v => root.isVolume ? root.setVolume(v) : root.setBrightness(v)
                onDragStarted: root.dragStarted()
                onDragEnded:   root.dragEnded()
            }

            // 100 % tick: everything right of it is amplified
            Rectangle {
                visible: root.isVolume
                x:       parent.width * 100 / root.limits.volMax - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width:   2
                height:  12
                radius:  1
                color:   Theme.fgMuted
                opacity: 0.45
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width:               root.sizing.valueW
            horizontalAlignment: Text.AlignRight
            text:                (root.isVolume ? root.volume : root.briPercent) + "%"
            font.family:         Theme.textFont
            font.pixelSize:      13
            font.weight:         700
            font.features:       { "tnum": 1 }
            color:               Theme.fgMain
            opacity:             root.off ? 0.6 : 1
        }

        // ── SIDE BUTTON (mic / Night Light) ───────────────────────────────────
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width:  1
            height: 26
            color:  Theme.outline
        }

        Rectangle {
            id: side
            anchors.verticalCenter: parent.verticalCenter
            width:  root.sizing.badge
            height: width
            radius: width / 2

            readonly property bool alert: root.isVolume && root.micMuted
            readonly property bool on:    !root.isVolume && root.nightMode > 0

            color: alert ? Qt.alpha(Theme.accentRed, 0.16)
                 : on    ? Qt.alpha(Theme.accent, 0.18)
                 : sideHover.hovered ? Theme.subtleFillHover : "transparent"
            scale: sideTap.pressed ? 0.92 : 1
            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            Text {
                anchors.centerIn: parent
                text:           root.isVolume ? (root.micMuted ? root.icons.mic.muted : root.icons.mic.on)
                                              : (root.icons.night[root.nightMode] ?? root.icons.night[0])
                font.family:    Theme.iconFont
                font.pixelSize: root.sizing.iconSize
                color:          side.alert ? Theme.accentRed : side.on ? Theme.accent : Theme.fgMuted
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            // Hit area past the circle, out to the pill's edge and the divider
            Item {
                anchors.fill:    parent
                anchors.margins: -(root.sizing.pillH - root.sizing.badge) / 2

                HoverHandler { id: sideHover; cursorShape: Qt.PointingHandCursor }
                TapHandler   { id: sideTap;   onTapped: root.isVolume ? root.toggleMic() : root.toggleNight() }
            }
        }
    }
}
