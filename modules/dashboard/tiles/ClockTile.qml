import QtQuick
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../shared" as Shared

// ClockTile — vertical clock (hours, dots, minutes) with the date below, after
// Caelestia's dashboard clock. Ticks only while visible. While a timer or the
// stopwatch exists the tile splits: a compact clock on top, the TimerPager below.
// An enabled alarm shows as a bell and its time under the date.

Shared.Tile {
    id: root

    property date now: new Date()
    property bool active: true

    // 0 = the full clock, 1 = split with the timer pager; the tile's size never changes
    property real split: Svc.Timers.active ? 1 : 0
    Behavior on split { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    implicitWidth:  110
    implicitHeight: column.implicitHeight + Theme.padCard * 2

    Timer {
        interval:         1000
        running:          root.visible
        repeat:           true
        triggeredOnStart: true
        onTriggered:      root.now = new Date()
    }

    Column {
        id: column
        anchors.centerIn: parent
        spacing: -8
        visible: root.split < 1
        opacity: 1 - root.split
        scale:   1 - 0.15 * root.split

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           Qt.formatTime(root.now, "hh")
            font.family:    Theme.textFont
            font.pixelSize: 40
            font.weight:    600
            font.features:  { "tnum": 1 }
            color:          Theme.accentBlue
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           "•••"
            font.family:    Theme.textFont
            font.pixelSize: 30
            color:          Theme.accent
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           Qt.formatTime(root.now, "mm")
            font.family:    Theme.textFont
            font.pixelSize: 40
            font.weight:    600
            font.features:  { "tnum": 1 }
            color:          Theme.accentBlue
        }
        Item { width: 1; height: 14 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           Qt.formatDate(root.now, "ddd, d MMM")
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }
        Item { width: 1; height: 20; visible: Svc.Timers.nextAlarm !== null }
        AlarmBadge { anchors.horizontalCenter: parent.horizontalCenter }
    }

    // ── SPLIT: COMPACT CLOCK + TIMERS ─────────────────────────────────────────
    Column {
        id: compact
        anchors.horizontalCenter: parent.horizontalCenter
        y:       Theme.padCard - 10 * (1 - root.split)
        visible: root.split > 0
        opacity: root.split
        spacing: -8

        // Hours over minutes like the full clock (no dots), large enough to fill the upper half
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           Qt.formatTime(root.now, "hh")
            font.family:    Theme.textFont
            font.pixelSize: 48
            font.weight:    600
            font.features:  { "tnum": 1 }
            color:          Theme.accentBlue
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           Qt.formatTime(root.now, "mm")
            font.family:    Theme.textFont
            font.pixelSize: 48
            font.weight:    600
            font.features:  { "tnum": 1 }
            color:          Theme.accentBlue
        }
        Item { width: 1; height: 14 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           Qt.formatDate(root.now, "ddd, d MMM")
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }
        Item { width: 1; height: 20; visible: Svc.Timers.nextAlarm !== null }
        AlarmBadge { anchors.horizontalCenter: parent.horizontalCenter }
    }

    Loader {
        anchors {
            left: parent.left; right: parent.right; top: compact.bottom; bottom: parent.bottom
            margins: Theme.padCard; topMargin: Theme.gapCard
        }
        active:  Svc.Timers.active || root.split > 0
        visible: root.split > 0
        opacity: root.split
        transform: Translate { y: 16 * (1 - root.split) }
        sourceComponent: TimerPager { active: root.active }
    }
}
