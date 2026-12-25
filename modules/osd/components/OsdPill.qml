import QtQuick
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"
import "../../../components/controls"

// OsdPill — the volume / brightness OSD as one pill shaped like the toasts: an
// icon badge (click mutes the output), the slider, the value and, past a
// divider, the mic mute (volume) or the Night Light mode (brightness) button.

Rectangle {
    id: root

    required property string activeType
    required property var    cfg   // OsdConfig

    signal used()   // the user changed something
    signal dragStarted()
    signal dragEnded()

    readonly property bool hovered:  pillHover.hovered
    HoverHandler { id: pillHover }

    readonly property int  volume:     Svc.Audio.volume
    readonly property bool muted:      Svc.Audio.muted
    readonly property bool micMuted:   Svc.Audio.micMuted
    readonly property int  briPercent: Svc.Brightness.percent
    readonly property int  nightMode:  Svc.NightLight.mode

    readonly property bool isVolume: activeType === "volume"
    readonly property bool off:      isVolume && muted

    // Shifts to the second accent as the volume goes past 75 %
    readonly property color sliderColor: {
        const t  = Math.max(0, Math.min(1, (root.volume - 75) / 75.0))
        const c1 = Qt.color(Theme.accentSlider)
        const c2 = Qt.color(Theme.accentSlider2)
        return Qt.rgba(c1.r + (c2.r - c1.r) * t, c1.g + (c2.g - c1.g) * t, c1.b + (c2.b - c1.b) * t, 1.0)
    }

    implicitWidth:  row.implicitWidth + 2 * cfg.sizing.padH
    implicitHeight: cfg.sizing.pillH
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
        x:       root.cfg.sizing.padH
        spacing: root.cfg.sizing.gap

        // ── ICON BADGE ────────────────────────────────────────────────────────
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width:  root.cfg.sizing.badge
            height: width
            radius: width / 2
            color:  root.off ? Theme.subtleFillHover : Qt.alpha(Theme.accent, 0.18)
            Behavior on color { ColorAnimation { duration: 150 } }

            Text {
                anchors.centerIn: parent
                scale:          root.iconScale
                text:           !root.isVolume ? root.cfg.brightnessIcon(root.briPercent)
                              : Svc.Audio.headphones && !root.muted ? root.cfg.icons.hp
                              : root.cfg.volumeIcon(root.volume, root.muted)
                font.family:    Theme.iconFont
                font.pixelSize: root.cfg.sizing.iconSize
                color:          root.off ? Theme.fgMuted : root.sliderColor
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            HoverHandler { enabled: root.isVolume; cursorShape: Qt.PointingHandCursor }
            TapHandler   { enabled: root.isVolume; onTapped: { Svc.Audio.toggleMute(Svc.Audio.sink); root.used() } }
        }

        // ── SLIDER ────────────────────────────────────────────────────────────
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width:  root.cfg.sizing.trackW
            height: slider.implicitHeight

            TrackSlider {
                id: slider
                anchors.fill: parent
                value:      root.isVolume ? root.volume : root.briPercent
                from:       root.isVolume ? 0 : root.cfg.limits.briMin
                to:         root.isVolume ? root.cfg.limits.volMax : root.cfg.limits.briMax
                wheelStep:  5
                fillColor:  root.sliderColor
                trackColor: Theme.subtleFillHover
                opacity:    root.off ? 0.35 : 1.0
                trackHeight:       root.cfg.sizing.trackH
                trackHeightActive: root.cfg.sizing.trackHActive
                thumbSize:         root.cfg.sizing.thumb
                thumbSizeActive:   root.cfg.sizing.thumbActive
                dotSize:           root.cfg.sizing.thumbDot
                Behavior on opacity { NumberAnimation { duration: 200 } }

                onMoved: v => {
                    root.isVolume ? Svc.Audio.setVolume(Svc.Audio.sink, v) : Svc.Brightness.set(v)
                    root.used()
                }
                onDragStarted: root.dragStarted()
                onDragEnded:   root.dragEnded()
            }

            // 100 % tick: everything right of it is amplified
            Rectangle {
                visible: root.isVolume
                x:       parent.width * 100 / root.cfg.limits.volMax - width / 2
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
            width:               root.cfg.sizing.valueW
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
            width:  root.cfg.sizing.badge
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
                text:           root.isVolume ? (root.micMuted ? root.cfg.icons.mic.muted : root.cfg.icons.mic.on)
                                              : (Svc.Toasts.nightIcons[root.nightMode] ?? Svc.Toasts.nightIcons[0])
                font.family:    Theme.iconFont
                font.pixelSize: root.cfg.sizing.iconSize
                color:          side.alert ? Theme.accentRed : side.on ? Theme.accent : Theme.fgMuted
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            // Hit area past the circle, out to the pill's edge and the divider
            Item {
                anchors.fill:    parent
                anchors.margins: -(root.cfg.sizing.pillH - root.cfg.sizing.badge) / 2

                HoverHandler { id: sideHover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    id: sideTap
                    onTapped: {
                        root.isVolume ? Svc.Audio.toggleMute(Svc.Audio.source) : Svc.NightLight.cycle()
                        root.used()
                    }
                }
            }
        }
    }
}
